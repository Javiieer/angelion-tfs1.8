// Regression tests, against a real MySQL/MariaDB server: database row locks
// must never stall the game dispatcher during player saves.
//
// Before the fix, the WAL write (`player_save_async_pending`) ran on the
// dispatcher and waited for row locks: its foreign key needs a shared lock on
// the player's `players` row, which another transaction (or the player's own
// in-flight flush) may hold. The whole game froze for innodb_lock_wait_timeout
// (50 s by default) per attempt, then the player was quarantined.
//
// Every scenario measures how long the dispatcher spent inside the save call,
// checks that it keeps running tasks while the row stays locked, and that the
// final persisted state (experience, bank balance, storage, items) is exact.

#include "../otpch.h"

#include "../chat.h"
#include "../container.h"
#include "../database.h"
#include "../events.h"
#include "../game.h"
#include "../globalevent.h"
#include "../iologindata.h"
#include "../item.h"
#include "../logger.h"
#include "../player.h"
#include "../save_manager.h"
#include "../scriptmanager.h"
#include "../tasks.h"
#include "../thread_pool.h"
#include "../world.h"
#include "../otserv.h"
#include "../vocation.h"
#include "disposable_database.h"
#include "test_support.h"

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <future>
#include <iostream>
#include <iterator>
#include <memory>
#include <latch>
#include <random>
#include <stdexcept>
#include <string>
#include <thread>
#include <vector>

#ifdef __linux__
#include <cerrno>
#include <sys/wait.h>
#include <unistd.h>
#endif

extern Game g_game;
extern Vocations g_vocations;
extern Chat* g_chat;
extern Events* g_events;
extern GlobalEvents* g_globalEvents;

struct TaskReactorTestAccess
{
	static void runOnceAsOwner(TaskReactor& reactor)
	{
		const auto previous = TaskReactor::currentReactor;
		TaskReactor::currentReactor = &reactor;
		reactor.runOnce();
		TaskReactor::currentReactor = previous;
	}
};

// Only report the numeric generation. Never dump SQL text or the fingerprint.
static std::string diagnosticGeneration(std::string_view header)
{
	if (header.empty()) { return "none"; }
	if (header.front() == '\'') { header.remove_prefix(1); }
	if (!header.starts_with("-- tfs-save:")) { return "invalid"; }
	header.remove_prefix(std::string_view("-- tfs-save:").size());
	const auto separator = header.find(':');
	if (separator == std::string_view::npos || separator == 0 || separator > 20 ||
	    header.find_first_not_of("0123456789") != separator) {
		return "invalid";
	}
	return std::string(header.substr(0, separator));
}

struct SaveManagerTestAccess
{
	// The save cycle's per-player save (saveAll): ordered, not required to be durable now.
	static bool orderedSave(Player& player) { return g_saveManager.schedulePlayerFlush(&player); }

	// Capture during admission, before the dispatcher can erase ActiveFlush.
	// The fixture drives the reactor manually on this thread. No callback,
	// extra pump, blocking get or worker-side access to the manager's maps.
	struct Watch
	{
		std::shared_future<SaveManager::FlushOutcome> completion;
		std::shared_ptr<std::atomic<bool>> ack;
		std::shared_ptr<const IOLoginData::PlayerSaveSnapshot> snapshot;
		bool workerWal = false;

		void capture(uint32_t guid)
		{
			const auto it = g_saveManager.activeFlushes.find(guid);
			if (it == g_saveManager.activeFlushes.end()) { return; }
			completion = it->second.completion;
			ack = it->second.walCommitted;
			snapshot = it->second.save;
			workerWal = it->second.walOnWorker;
		}

		bool ready() const
		{
			return completion.valid() && completion.wait_for(std::chrono::milliseconds(0)) == std::future_status::ready;
		}

		std::string result() const
		{
			if (!completion.valid()) { return "missing"; }
			if (!ready()) { return "waiting"; }
			try {
				const auto& outcome = completion.get();
				using R = IOLoginData::FlushResult;
				const char* name = "unknown";
				switch (outcome.result) {
					case R::Committed: name = "committed"; break;
					case R::Failed: name = "failed"; break;
					case R::Busy: name = "busy"; break;
					case R::Indeterminate: name = "indeterminate"; break;
				}
				return fmt::format("{} wal_failed={}", name, outcome.walFailed);
			} catch (...) {
				return "exception";
			}
		}

		void reportState(uint32_t guid, std::string_view stage, double elapsed) const
		{
			const auto& m = g_saveManager;
			const auto active = m.activeFlushes.find(guid);
			const auto held = m.retainedFailures.find(guid);
			const char* source = "none";
			if (held != m.retainedFailures.end()) {
				using S = SaveManager::RecoverySource;
				switch (held->second.source) {
					case S::RamOnly: source = "ram"; break;
					case S::FileVerified: source = "file-readback"; break;
					case S::WalConfirmed: source = "wal"; break;
				}
			}
			std::cerr << fmt::format(
			    "[rowdiag] stage={} elapsed_ms={:.3f} pending={} in_flight={} successor={} active={} same_job={} "
			    "quarantine={} retained={} retained_exact={} worker_wal={} generation={} ack={} outcome={}\n",
			    stage, elapsed, m.hasPendingPlayerSave(guid), m.flushInFlight.contains(guid),
			    m.pendingFlushes.contains(guid), active != m.activeFlushes.end(),
			    active != m.activeFlushes.end() && active->second.save == snapshot, m.hasFailedRecovery(guid), source,
			    held != m.retainedFailures.end() && snapshot && held->second.save.walHeader == snapshot->walHeader &&
			        held->second.save.queries == snapshot->queries,
			    workerWal, snapshot ? diagnosticGeneration(snapshot->walHeader) : "none",
			    ack && ack->load(std::memory_order_acquire), result());
		}

		bool waitingForRow(uint32_t guid) const
		{
			const auto& m = g_saveManager;
			auto it = m.activeFlushes.find(guid);
			return it != m.activeFlushes.end() && it->second.save == snapshot && m.flushInFlight.contains(guid) &&
			       !m.pendingFlushes.contains(guid) && !m.hasFailedRecovery(guid) && !m.retainedFailures.contains(guid) &&
			       workerWal && snapshot && !snapshot->walHeader.empty() && ack && !ack->load(std::memory_order_acquire) &&
			       completion.valid() && !ready();
		}

		void checkCommitted(uint32_t guid) const
		{
			// The worker posts its callback just before fulfilling the promise.
			CHECK(completion.valid() && completion.wait_for(std::chrono::seconds(1)) == std::future_status::ready);
			CHECK(completion.get().result == IOLoginData::FlushResult::Committed && !completion.get().walFailed);
			CHECK(ack && ack->load(std::memory_order_acquire));
			CHECK(!g_saveManager.activeFlushes.contains(guid) && !g_saveManager.retainedFailures.contains(guid));
		}
	};

	static bool expireFinalDrain() { return g_saveManager.drainUntil(true, std::chrono::steady_clock::now()); }
	static void preserveVolatile(std::string_view reason) { g_saveManager.preserveVolatileSnapshots(reason); }
};

namespace {

bool orderedSave(Player& player) { return SaveManagerTestAccess::orderedSave(player); }
bool noWaitUnsupported = false;

#ifdef __linux__
// Re-exec only this test, on the same private fixture, with a distinct pid and
// a fresh SQL connection. Never treat a connection error as ownership denial.
int probeClaim(bool expectFree)
{
	alarm(5);
	connectDisposableDatabase();
	GameWorlds contender;
	contender.setCurrentWorld(61013);
	std::string error;
	const bool acquired = contender.claimCurrentWorld(error);
	if (acquired) {
		return contender.releaseCurrentWorldClaim() && expectFree ? EXIT_SUCCESS : EXIT_FAILURE;
	}
	return !expectFree && error.find("is already running") != std::string::npos ? EXIT_SUCCESS : EXIT_FAILURE;
}

std::string_view cutMode;
constexpr int CUT_EXIT = 85;

void runFixtureProcess(char* mode, int expected)
{
	char self[] = "/proc/self/exe";
	char* args[] = {self, mode, nullptr};
	const pid_t child = fork();
	if (child == 0) {
		execve(self, args, environ);
		_exit(127);
	}
	CHECK(child > 0);
	int status = 0;
	pid_t result;
	do {
		result = waitpid(child, &status, 0);
	} while (result == -1 && errno == EINTR);
	CHECK(result == child && WIFEXITED(status) && WEXITSTATUS(status) == expected);
}

void checkIndependentClaim(bool expectFree)
{
	char held[] = "--probe-held";
	char available[] = "--probe-free";
	runFixtureProcess(expectFree ? available : held, EXIT_SUCCESS);
}
#endif

using Clock = std::chrono::steady_clock;
using std::chrono::milliseconds;

constexpr uint32_t ACCOUNT_ID = 930001;
constexpr uint32_t PLAYER_ROW_LOCK = 930011;
constexpr uint32_t PLAYER_OTHER = 930012;
constexpr uint32_t PLAYER_SELF = 930013;
constexpr uint32_t PLAYER_DURABLE = 930014;
constexpr uint32_t PLAYER_CRASH = 930015;
constexpr uint32_t PLAYER_SHUTDOWN = 930016;
constexpr uint32_t PLAYER_WAL_FAIL = 930017;
constexpr uint32_t PLAYER_GAP = 930018;
constexpr uint32_t PLAYER_VOLATILE = 930019;
constexpr uint32_t PLAYER_PRE_WAL = 930020;
constexpr uint32_t PLAYER_POST_WAL = 930021;
constexpr uint32_t MASS_FIRST = 930100;
constexpr uint32_t MASS_COUNT = 40;
constexpr uint32_t STORAGE_KEY = 47101;
constexpr int LOCK_WAIT_TIMEOUT_SECONDS = 2;
constexpr int WORKER_LOCK_WAIT_SECONDS = 30;
constexpr int WORKERS = 2;
// Half the lock wait the dispatcher used to sit through (2 s here, 50 s by
// default): a lock wait always exceeds it. A tighter budget measures disk speed
// instead, because the WAL commit still fsyncs on the dispatcher: on a WSL2
// virtual disk a single commit took up to 418 ms with no lock involved, and
// under 3 ms with innodb_flush_log_at_trx_commit=2.
constexpr milliseconds DISPATCHER_BUDGET{LOCK_WAIT_TIMEOUT_SECONDS * 1000 / 2};

double msSince(Clock::time_point start)
{
	return std::chrono::duration<double, std::milli>(Clock::now() - start).count();
}

uint64_t queryNumber(std::string_view query)
{
	auto row = Database::getInstance().storeQuery(query);
	CHECK(row != nullptr);
	return row ? row->getNumber<uint64_t>("value") : 0;
}

uint64_t walRows(uint32_t guid)
{
	return queryNumber(fmt::format("SELECT COUNT(*) AS value FROM `player_save_async_pending` WHERE `guid`={}", guid));
}

void execSql(std::string_view query) { CHECK(Database::getInstance().executeQuery(query)); }

void dispatch(const std::function<void()>& callback)
{
	std::exception_ptr failure;
	bool ran = false;
	CHECK(g_dispatcher.addTask([&] {
		ran = true;
		try {
			callback();
		} catch (...) {
			failure = std::current_exception();
		}
	}));
	TaskReactorTestAccess::runOnceAsOwner(g_reactor);
	CHECK(ran);
	if (failure) {
		std::rethrow_exception(failure);
	}
}

// Milliseconds the dispatcher spent running `callback`.
double timedDispatch(const std::function<void()>& callback)
{
	double elapsed = 0;
	dispatch([&] {
		const auto start = Clock::now();
		callback();
		elapsed = msSince(start);
	});
	return elapsed;
}

bool pumpUntil(const std::function<bool()>& done, milliseconds limit)
{
	const auto deadline = Clock::now() + limit;
	while (!done() && Clock::now() < deadline) {
		TaskReactorTestAccess::runOnceAsOwner(g_reactor);
		std::this_thread::sleep_for(milliseconds(1));
	}
	return done();
}

// Stand-in for the game loop (movement, combat, monsters, Lua events, scheduler
// tasks all run as dispatcher tasks): posts a task every 2 ms for `window` and
// returns the worst time one took to be picked up and run.
double worstDispatcherLatency(milliseconds window)
{
	double worst = 0;
	uint32_t ran = 0;
	const auto deadline = Clock::now() + window;
	while (Clock::now() < deadline) {
		const auto posted = Clock::now();
		double latency = -1;
		CHECK(g_dispatcher.addTask([&] {
			latency = msSince(posted);
			++ran;
		}));
		TaskReactorTestAccess::runOnceAsOwner(g_reactor);
		worst = std::max(worst, latency < 0 ? msSince(posted) : latency);
		std::this_thread::sleep_for(milliseconds(2));
	}
	CHECK(ran > 0);
	return worst;
}

void report(std::string_view what, double ms) { std::cout << "[wal-blocking] " << what << " ms=" << ms << '\n'; }

class Connection
{
public:
	Connection()
	{
		handle = mysql_init(nullptr);
		CHECK(handle != nullptr);
		auto env = [](const char* key, const char* fallback) {
			const char* value = std::getenv(key);
			return value ? value : fallback;
		};
		const char* socket = std::getenv("TFS_TEST_DB_SOCKET");
		CHECK(mysql_real_connect(handle, env("TFS_TEST_DB_HOST", "127.0.0.1"), env("TFS_TEST_DB_USER", "root"),
		                         env("TFS_TEST_DB_PASS", ""), std::getenv("TFS_TEST_DB_NAME"),
		                         std::atoi(env("TFS_TEST_DB_PORT", "3306")), socket && *socket ? socket : nullptr,
		                         0) != nullptr);
	}
	~Connection() { mysql_close(handle); }
	Connection(const Connection&) = delete;
	Connection& operator=(const Connection&) = delete;
	void run(const std::string& query) { CHECK(tryRun(query)); }
	bool tryRun(const std::string& query)
	{
		const bool ok = mysql_query(handle, query.c_str()) == 0;
		if (MYSQL_RES* result = mysql_store_result(handle)) {
			mysql_free_result(result);
		}
		return ok;
	}
	// One consistent, non-locking observation on a separate SQL session.
	std::vector<std::string> readOne(const std::string& query)
	{
		if (mysql_query(handle, query.c_str()) != 0) {
			throw std::runtime_error(fmt::format("rowdiag read failed errno={}", mysql_errno(handle)));
		}
		std::unique_ptr<MYSQL_RES, decltype(&mysql_free_result)> rows(mysql_store_result(handle), &mysql_free_result);
		CHECK(rows && mysql_num_rows(rows.get()) == 1);
		const auto row = mysql_fetch_row(rows.get());
		CHECK(row != nullptr);
		const auto sizes = mysql_fetch_lengths(rows.get());
		CHECK(sizes != nullptr);
		std::vector<std::string> result;
		for (unsigned int i = 0; i < mysql_num_fields(rows.get()); ++i) {
			CHECK(row[i] != nullptr);
			result.emplace_back(row[i], sizes[i]);
		}
		return result;
	}
	uint64_t session() { return std::stoull(readOne("SELECT CONNECTION_ID()").at(0)); }

	// Capture the server error before any result cleanup or rollback.
	unsigned int probePlayer(uint32_t guid)
	{
		run("START TRANSACTION");
		const auto sql = fmt::format("SELECT id FROM players WHERE id={} FOR UPDATE NOWAIT", guid);
		const bool acquired = mysql_query(handle, sql.c_str()) == 0;
		const auto error = acquired ? 0u : mysql_errno(handle);
		bool found = false;
		if (acquired) {
			std::unique_ptr<MYSQL_RES, decltype(&mysql_free_result)> rows(mysql_store_result(handle), &mysql_free_result);
			found = rows && mysql_num_rows(rows.get()) == 1;
		}
		run("ROLLBACK");
		CHECK(acquired ? found : error != 0);
		return error;
	}
	unsigned int lastErrno() { return mysql_errno(handle); }

private:
	MYSQL* handle = nullptr;
};
// For code outside this namespace, where ::Connection (the server's) makes the name ambiguous.
using TestConnection = Connection;

// Another client (an AAC, a tool, a slow statement) holding an exclusive lock
// on some rows until released.
class RowLockHolder
{
public:
	// isolation: e.g. "REPEATABLE READ" for a gap lock, which the server default may not give.
	explicit RowLockHolder(const std::string& lockingSelect, std::string_view isolation = {})
	{
		if (!isolation.empty()) {
			connection.run(fmt::format("SET TRANSACTION ISOLATION LEVEL {}", isolation));
		}
		connection.run("START TRANSACTION");
		connection.run(lockingSelect);
	}
	explicit RowLockHolder(uint32_t guid) :
	    RowLockHolder(fmt::format("SELECT `id` FROM `players` WHERE `id`={} FOR UPDATE", guid))
	{}
	uint64_t session() { return connection.session(); }
	~RowLockHolder()
	{
		try {
			release();
		} catch (...) {
			std::cerr << "[wal-blocking] row lock release failed during cleanup\n";
		}
	}
	void release()
	{
		if (!released) {
			released = true;
			connection.run("COMMIT");
		}
	}
	// Releases from another thread after `delay` (mysql client calls need a
	// per-thread init).
	std::jthread releaseAfter(milliseconds delay)
	{
		return std::jthread([this, delay] {
			mysql_thread_init();
			std::this_thread::sleep_for(delay);
			release();
			mysql_thread_end();
		});
	}

private:
	Connection connection;
	bool released = false;
};

// True once some other session holds this player's `players` row: a NOWAIT
// locking read from a fresh session is refused (MySQL 3572, MariaDB 1205).
bool playersRowLockedElsewhere(Connection& probe, uint32_t guid)
{
	probe.run("START TRANSACTION");
	const bool free = probe.tryRun(fmt::format("SELECT `id` FROM `players` WHERE `id`={} FOR UPDATE NOWAIT", guid));
	const unsigned int error = free ? 0 : probe.lastErrno();
	probe.run("ROLLBACK");
	return error == 3572 || error == 1205;
}

// Polls until the player's own flush holds its `players` row, instead of
// sleeping a fixed time and hoping the worker got there.
bool waitForFlushHoldingRow(uint32_t guid, milliseconds limit)
{
	Connection probe;
	const auto deadline = Clock::now() + limit;
	while (Clock::now() < deadline) {
		if (playersRowLockedElsewhere(probe, guid)) {
			return true;
		}
		std::this_thread::sleep_for(milliseconds(5));
	}
	return false;
}

// Sets innodb_lock_wait_timeout on every worker's own session (one task per worker).
void setWorkerLockWait(int seconds)
{
	const std::string query = fmt::format("SET SESSION innodb_lock_wait_timeout={}", seconds);
	std::latch everyWorker(WORKERS);
	std::vector<std::future<bool>> sessions;
	for (int i = 0; i < WORKERS; ++i) {
		sessions.push_back(g_threadPool.submit_task([&] {
			const bool ok = Database::getInstance().executeQuery(query);
			everyWorker.arrive_and_wait();
			return ok;
		}));
	}
	for (auto& session : sessions) {
		CHECK(session.get());
	}
}

// Holds every save worker until opened.
class WorkerGate
{
public:
	WorkerGate() : gate(release.get_future().share())
	{
		std::latch started(WORKERS);
		for (int i = 0; i < WORKERS; ++i) {
			blockers.push_back(g_threadPool.submit_task([gate = gate, &started] {
				started.count_down();
				gate.wait();
			}));
		}
		started.wait(); // every worker is parked here, none is free to run a save
	}
	WorkerGate(const WorkerGate&) = delete;
	WorkerGate& operator=(const WorkerGate&) = delete;
	~WorkerGate() { open(); }
	void open()
	{
		if (!opened) {
			opened = true;
			release.set_value();
			for (auto& blocker : blockers) {
				blocker.get();
			}
		}
	}

private:
	bool opened = false;
	std::promise<void> release;
	std::shared_future<void> gate;
	std::vector<std::future<void>> blockers;
};

struct PersistedState
{
	uint64_t experience = 0;
	uint64_t bankBalance = 0;
	int64_t storage = 0;
	uint32_t coins = 0;
};

std::shared_ptr<Player> makeOnlinePlayer(uint32_t guid)
{
	auto player = std::make_shared<Player>(nullptr);
	player->setGUID(guid);
	player->setName(fmt::format("WalBlock{}", guid));
	player->setGroup(g_game.groups.getSharedGroup(1));
	player->setTown(g_game.map.towns.getSharedTown(1));
	CHECK(player->setVocation(0));
	player->setLastDepotId(1);
	player->setID();
	return player;
}

PersistedState mutate(Player& player, uint64_t seed)
{
	player.addExperience(nullptr, 10 + seed % 40); // never reaches level 2
	player.setBankBalance(60000 + seed);
	player.setStorageValue(STORAGE_KEY, static_cast<int64_t>(8000 + seed));
	if (!player.getInventoryItem(CONST_SLOT_BACKPACK)) {
		auto bag = Item::CreateItem(ITEM_BAG);
		CHECK(bag != nullptr);
		static_cast<Cylinder&>(player).internalAddThing(CONST_SLOT_BACKPACK, bag.get());
	}
	auto* bag = player.getInventoryItem(CONST_SLOT_BACKPACK)->getContainer();
	CHECK(bag != nullptr);
	auto coins = Item::CreateItem(ITEM_GOLD_COIN, static_cast<uint16_t>(1 + seed % 90));
	CHECK(coins != nullptr);
	bag->internalAddThing(coins.get());
	return PersistedState{player.getExperience(), player.getBankBalance(),
	                      player.getStorageValue(STORAGE_KEY).value_or(0), player.getItemTypeCount(ITEM_GOLD_COIN)};
}

PersistedState loadAsNewSession(uint32_t guid)
{
	PersistedState state;
	dispatch([&] {
		auto session = std::make_shared<Player>(nullptr);
		CHECK(IOLoginData::loadPlayerById(session.get(), guid));
		state = PersistedState{session->getExperience(), session->getBankBalance(),
		                       session->getStorageValue(STORAGE_KEY).value_or(0),
		                       session->getItemTypeCount(ITEM_GOLD_COIN)};
	});
	return state;
}

bool sameState(const PersistedState& a, const PersistedState& b)
{
	if (a.experience != b.experience || a.bankBalance != b.bankBalance || a.storage != b.storage ||
	    a.coins != b.coins) {
		std::cerr << "  expected exp=" << a.experience << " bank=" << a.bankBalance << " storage=" << a.storage
		          << " coins=" << a.coins << "\n  actual   exp=" << b.experience << " bank=" << b.bankBalance
		          << " storage=" << b.storage << " coins=" << b.coins << '\n';
		return false;
	}
	return true;
}

// Separate the lock witness from the committed-state reader. Neither uses
// the engine connection, drives the reactor or accesses a worker session.
struct RowEvidence
{
	Connection witness, reader;
	SaveManagerTestAccess::Watch job;
	const Clock::time_point start = Clock::now();
	const uint64_t witnessId = witness.session(), readerId = reader.session();
	const uint64_t engineId = queryNumber("SELECT CONNECTION_ID() AS value");

	RowEvidence()
	{
		CHECK(witnessId != readerId && witnessId != engineId && readerId != engineId);
		witness.run("SET SESSION innodb_lock_wait_timeout=1");
		reader.run("SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED");
		reader.run("SET autocommit=1");
	}

	unsigned int probe(std::string_view stage)
	{
		const auto t = Clock::now();
		const auto error = witness.probePlayer(PLAYER_ROW_LOCK);
		std::cerr << fmt::format("[rowdiag] probe={} errno={} probe_ms={:.3f} elapsed_ms={:.3f}\n",
		                         stage, error, msSince(t), msSince(start));
		CHECK(witness.session() == witnessId);
		return error;
	}

	static bool blocked(unsigned int error) { return error == 1205 || error == 3572; }

	struct State
	{
		PersistedState player;
		uint64_t storageRows;
		uint64_t wal;
	};

	State observe(std::string_view stage)
	{
		const auto fields = reader.readOne(fmt::format(
		    "SELECT CONNECTION_ID(),p.experience,p.balance,"
		    "(SELECT COUNT(*) FROM player_storage WHERE player_id=p.id AND `key`={}),"
		    "COALESCE((SELECT `value` FROM player_storage WHERE player_id=p.id AND `key`={}),0),"
		    "COALESCE((SELECT SUM(`count`) FROM player_items WHERE player_id=p.id AND itemtype={}),0),"
		    "(SELECT COUNT(*) FROM player_save_async_pending WHERE guid=p.id),"
		    "COALESCE((SELECT query_text FROM player_save_async_pending WHERE guid=p.id AND query_index=0),'') "
		    "FROM players p WHERE p.id={}", STORAGE_KEY, STORAGE_KEY, static_cast<uint32_t>(ITEM_GOLD_COIN), PLAYER_ROW_LOCK));
		CHECK(fields.size() == 8 && std::stoull(fields[0]) == readerId);
		const auto coins = std::stoull(fields[5]);
		CHECK(coins <= UINT32_MAX);
		const State state{{std::stoull(fields[1]), std::stoull(fields[2]), std::stoll(fields[4]),
		                   static_cast<uint32_t>(coins)}, std::stoull(fields[3]), std::stoull(fields[6])};
		const bool match = !fields[7].empty() && job.snapshot && job.snapshot->walHeader == "'" + fields[7] + "'";
		std::cerr << fmt::format(
		    "[rowdiag] sql={} elapsed_ms={:.3f} exp={} bank={} storage_rows={} storage={} coins={} "
		    "wal_rows={} sql_generation={} header_match={}\n",
		    stage, msSince(start), state.player.experience, state.player.bankBalance, state.storageRows,
		    state.player.storage, state.player.coins, state.wal, diagnosticGeneration(fields[7]), match);
		return state;
	}

	void trace(std::string_view stage) const { job.reportState(PLAYER_ROW_LOCK, stage, msSince(start)); }
};

// The test thread drives the reactor between polls. In the GCC 14.2 -O3
// fixture the post-dispatch check reused a pre-dispatch lookup. Keep this
// observation opaque to caller-side IPA, without pumping another reactor turn.
// This is not a synchronization primitive. Only the reactor owner polls here.
#if defined(__has_attribute)
#if __has_attribute(noipa)
[[gnu::noipa]]
#endif
#endif
bool flushed(uint32_t guid) { return !g_saveManager.hasPendingPlayerSave(guid); }

struct BarrierProbe
{
	std::atomic<bool> fired{false};
	std::atomic<bool> drained{false};
	void attach(uint32_t guid)
	{
		g_saveManager.drainPlayerFlushAsync(guid, [this](bool ok) {
			drained.store(ok, std::memory_order_release);
			fired.store(true, std::memory_order_release);
		});
	}
};

struct RuntimeGuard
{
	~RuntimeGuard()
	{
		g_threadPool.shutdown();
		g_dispatcher.stop();
		g_reactor.drain();
		g_dispatcher.shutdown();
		shutdownLogger();
	}
};

struct WorldEventsGuard
{
	GlobalEvents globalEvents;
	Events events;
	Chat chat;
	GlobalEvents* previousGlobalEvents = g_globalEvents;
	Events* previousEvents = g_events;
	Chat* previousChat = g_chat;
	WorldEventsGuard()
	{
		g_globalEvents = &globalEvents;
		g_events = &events;
		g_chat = &chat;
	}
	~WorldEventsGuard()
	{
		g_globalEvents = previousGlobalEvents;
		g_events = previousEvents;
		g_chat = previousChat;
	}
};

void seedCharacters()
{
	execSql(fmt::format("INSERT IGNORE INTO `accounts` (`id`, `name`, `password`) VALUES ({}, 'walblock_acc', 'x')",
	                    ACCOUNT_ID));
	std::vector<uint32_t> guids{PLAYER_ROW_LOCK, PLAYER_OTHER,    PLAYER_SELF,    PLAYER_DURABLE,
	                            PLAYER_CRASH,    PLAYER_SHUTDOWN, PLAYER_WAL_FAIL, PLAYER_GAP, PLAYER_VOLATILE,
	                            PLAYER_PRE_WAL, PLAYER_POST_WAL};
	for (uint32_t i = 0; i < MASS_COUNT; ++i) {
		guids.push_back(MASS_FIRST + i);
	}
	for (uint32_t guid : guids) {
		execSql(fmt::format("INSERT IGNORE INTO `players` (`id`, `name`, `account_id`, `town_id`, `conditions`) "
		                    "VALUES ({}, 'WalBlock{}', {}, 1, '')",
		                    guid, guid, ACCOUNT_ID));
	}
	// The in-flight flush of PLAYER_SELF updates this row after `players`.
	execSql(fmt::format("INSERT IGNORE INTO `player_storage` (`player_id`, `key`, `value`) VALUES ({}, {}, 1)",
	                    PLAYER_SELF, STORAGE_KEY));
}

} // namespace

TEST_CASE(row_locks_never_stall_the_dispatcher_during_saves)
{
	connectDisposableDatabase();
	CHECK(initLogger());
	const auto root = std::filesystem::path(__FILE__).parent_path().parent_path().parent_path();
	std::filesystem::current_path(root);

	CHECK(ScriptingManager::getInstance().loadPreItems());
	CHECK(Item::items.loadFromOtb("data/items/items.otb"));
	CHECK(Item::items.loadFromXml());
	CHECK(g_vocations.loadFromXml());
	CHECK(g_game.groups.load());

	auto town = std::make_shared<Town>(1);
	town->setName("WalBlockTown");
	town->setTemplePos(Position(100, 100, 7));
	g_game.map.towns.addTown(1, town);

#ifdef __linux__
	if (cutMode.empty())
#endif
	{
		seedCharacters();
	}

	g_dispatcher.start();
	g_threadPool.start(WORKERS);
	RuntimeGuard runtime;
	WorldEventsGuard world;

	// Shorten the lock wait on this test's own sessions only (Database keeps one
	// connection per thread): this thread, the dispatcher and every worker.
	const std::string shortLockWait =
	    fmt::format("SET SESSION innodb_lock_wait_timeout={}", LOCK_WAIT_TIMEOUT_SECONDS);
	execSql(shortLockWait);
	dispatch([&] { execSql(shortLockWait); });
	// The workers wait long enough that no scenario's worker gives up while the
	// test still holds a lock on purpose (scenario 7 shortens it again).
	setWorkerLockWait(WORKER_LOCK_WAIT_SECONDS);

	bool noWait = false;
	unsigned probeError = 0;
	dispatch([&] {
		noWait = Database::getInstance().executeQuery("SELECT `id` FROM `players` WHERE 1=0 FOR UPDATE NOWAIT");
		probeError = Database::getInstance().getLastErrno();
	});
	if (!noWait) {
		// Only the missing syntax is a skip; any other probe error is a failure.
		if (probeError != 1064 /* ER_PARSE_ERROR */) {
			CHECK(probeError == 1064);
			return;
		}
		// Without NOWAIT (MySQL < 8.0.1, MariaDB < 10.3) the save waits for locks, as before.
		std::cout << "[SKIP] the database server does not support FOR UPDATE NOWAIT\n";
		noWaitUnsupported = true;
		return;
	}

#ifdef __linux__
	// Only a disposable database is allowed here. The parent starts two
	// independent processes per boundary. No test reuses a crashed worker.
	if (!cutMode.empty()) {
		const bool before = cutMode.ends_with("-before");
		const uint32_t guid = before ? PLAYER_PRE_WAL : PLAYER_POST_WAL;
		if (cutMode.starts_with("--cut-")) {
			WorkerGate blocked; // neither A nor B can be applied by a worker
			auto player = makeOnlinePlayer(guid);
			dispatch([&] {
				mutate(*player, 1);
				CHECK(g_saveManager.savePlayer(player.get())); // confirmed A
			});
			CHECK(walRows(guid) > 0);
			std::unique_ptr<RowLockHolder> lock;
			if (before) {
				lock = std::make_unique<RowLockHolder>(guid);
			}
			dispatch([&] {
				mutate(*player, 2);
				const auto result = g_saveManager.savePlayerSyncResult(player.get(), true);
				using R = SaveManager::SyncSaveResult;
				CHECK(result == (before ? R::AwaitingWal : R::Queued));
				CHECK(SaveManager::confirmed(result) == !before);
			});
			std::_Exit(CUT_EXIT); // no destructors, no drain, no emergency export
		}
		CHECK(walRows(guid) > 0);
		PersistedState expected;
		dispatch([&] {
			CHECK(g_saveManager.recoverPendingFlushes());
			CHECK(!g_saveManager.hasFailedRecovery(guid));
			auto reference = makeOnlinePlayer(guid);
			expected = mutate(*reference, 1);
			if (!before) {
				expected = mutate(*reference, 2);
			}
		});
		CHECK(walRows(guid) == 0);
		CHECK(sameState(expected, loadAsNewSession(guid)));
		dispatch([&] { CHECK(g_saveManager.recoverPendingFlushes()); });
		CHECK(sameState(expected, loadAsNewSession(guid)));
		return;
	}
	char cutBefore[] = "--cut-before", replayBefore[] = "--replay-before";
	char cutAfter[] = "--cut-after", replayAfter[] = "--replay-after";
	runFixtureProcess(cutBefore, CUT_EXIT);
	runFixtureProcess(replayBefore, EXIT_SUCCESS);
	runFixtureProcess(cutAfter, CUT_EXIT);
	runFixtureProcess(replayAfter, EXIT_SUCCESS);
	std::cout << "[wal-blocking] pre/post WAL process exits and fresh replays passed\n";
#endif

	// 1. Another transaction holds the player's `players` row (the original
	//    report: the WAL insert's foreign key waited for it on the dispatcher).
	//    Other players keep saving meanwhile.
	{
		std::cout << "[wal-blocking] external row lock\n";
		auto online = makeOnlinePlayer(PLAYER_ROW_LOCK);
		auto other = makeOnlinePlayer(PLAYER_OTHER);
		PersistedState expected, otherExpected;
		RowEvidence evidence;
		CHECK(evidence.probe("free-control") == 0);
		const auto initial = evidence.observe("baseline");
		CHECK(initial.wal == 0);
		auto lock = std::make_unique<RowLockHolder>(PLAYER_ROW_LOCK);
		const auto holderId = lock->session();
		std::cerr << fmt::format("[rowdiag] engine={} holder={} witness={} reader={} requested_worker_wait_s={}\n",
		                         evidence.engineId, holderId, evidence.witnessId, evidence.readerId, WORKER_LOCK_WAIT_SECONDS);
		CHECK(holderId != evidence.engineId && holderId != evidence.readerId && holderId != evidence.witnessId);
		CHECK(RowEvidence::blocked(evidence.probe("locked-before-save")));
#ifdef TFS_SAVE_MANAGER_NOWAIT
		// savePlayer() promises a durable WAL: with the row locked it refuses at
		// once, writes and queues nothing, and does not quarantine.
		SaveManager::DurableSaveResult durable{};
		const double durableMs = timedDispatch([&] {
			mutate(*online, 1);
			durable = g_saveManager.savePlayerDurable(online.get());
		});
		report("savePlayer (durable), row locked by another transaction", durableMs);
		CHECK(durable == SaveManager::DurableSaveResult::Busy);
		CHECK(durableMs < DISPATCHER_BUDGET.count());
		CHECK(!g_saveManager.hasPendingPlayerSave(PLAYER_ROW_LOCK));
		CHECK(walRows(PLAYER_ROW_LOCK) == 0);
		dispatch([&] { CHECK(!g_saveManager.canSaveDurableNow(PLAYER_ROW_LOCK)); });
		dispatch([&] { CHECK(g_saveManager.canSaveDurableNow(PLAYER_OTHER)); });
#endif
		evidence.trace("after-durable-busy");
		const auto busy = evidence.observe("after-durable-busy");
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_ROW_LOCK));
		CHECK(busy.wal == 0 && busy.storageRows == initial.storageRows && sameState(initial.player, busy.player));
		CHECK(RowEvidence::blocked(evidence.probe("locked-before-ordered")));

		// The save cycle's save is ordered: queued now, written by a worker.
		bool queued = false;
		const double saveMs = timedDispatch([&] {
			expected = mutate(*online, 1);
			queued = orderedSave(*online);
			evidence.job.capture(PLAYER_ROW_LOCK);
		});
		report("save cycle save, row locked by another transaction", saveMs);
		evidence.trace("admitted");
		const auto admitted = evidence.observe("admitted");
		CHECK(queued);
		CHECK(saveMs < DISPATCHER_BUDGET.count());
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_ROW_LOCK));

		const double latency = worstDispatcherLatency(milliseconds(400));
		evidence.trace("after-latency-window");
		report("worst dispatcher task latency while the row stays locked", latency);
		CHECK(latency < DISPATCHER_BUDGET.count());

		const double otherMs = timedDispatch([&] {
			otherExpected = mutate(*other, 2);
			CHECK(g_saveManager.savePlayer(other.get())); // durable: its WAL is written now
		});
		report("savePlayer of another player meanwhile", otherMs);
		CHECK(walRows(PLAYER_OTHER) > 0 || flushed(PLAYER_OTHER));
		CHECK(otherMs < DISPATCHER_BUDGET.count());
		CHECK(pumpUntil([] { return flushed(PLAYER_OTHER); }, milliseconds(5000)));
		evidence.trace("before-other-reload");
		CHECK(sameState(otherExpected, loadAsNewSession(PLAYER_OTHER)));
		evidence.trace("after-other-reload");
		const auto beforeRelease = evidence.observe("pre-check");
		const auto currentHolder = lock->session();
		std::cerr << fmt::format("[rowdiag] current_holder={} original_holder={}\n", currentHolder, holderId);
		const auto conflict = evidence.probe("pre-check");
		evidence.trace("pre-check");
		CHECK(!flushed(PLAYER_ROW_LOCK)); // still waiting for its row, on a worker

		CHECK(currentHolder == holderId);
		CHECK(RowEvidence::blocked(conflict));
		CHECK(evidence.job.waitingForRow(PLAYER_ROW_LOCK));
		CHECK(admitted.wal == 0 && admitted.storageRows == initial.storageRows && sameState(initial.player, admitted.player));
		CHECK(beforeRelease.wal == 0 && beforeRelease.storageRows == initial.storageRows &&
		      sameState(initial.player, beforeRelease.player));

		lock->release();
		CHECK(pumpUntil([] { return flushed(PLAYER_ROW_LOCK); }, milliseconds(10000)));
		evidence.trace("released-and-pumped");
		const auto persisted = evidence.observe("released-and-pumped");
		evidence.job.checkCommitted(PLAYER_ROW_LOCK);
		evidence.trace("commit-checked");
		CHECK(evidence.probe("free-after-commit") == 0);
		CHECK(persisted.wal == 0 && persisted.storageRows == 1 && sameState(expected, persisted.player));
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_ROW_LOCK));
		CHECK(walRows(PLAYER_ROW_LOCK) == 0);
		CHECK(sameState(expected, loadAsNewSession(PLAYER_ROW_LOCK)));
	}

	// Additional diagnostic only. Runs in the parent after the original row-lock
	// assertion and before the self-lock case. Never advances the reactor in a poll.
	{
		constexpr uint32_t id = 930022;
		const auto driver = std::this_thread::get_id();
		const auto started = Clock::now();
		uint32_t seq = 0;
		uint32_t epoch = 0; // fixture session ordinal, not an engine or DB generation
		TestConnection reader, witness;
		auto holder = std::make_unique<TestConnection>();
		const auto engineId = queryNumber("SELECT CONNECTION_ID() AS value");
		const auto connectionEpoch = Database::getInstance().connectionGeneration();
		auto holderId = holder->session();
		const auto readerId = reader.session(), witnessId = witness.session();
		CHECK(holderId != readerId && holderId != witnessId && readerId != witnessId);
		CHECK(engineId != holderId && engineId != readerId && engineId != witnessId);
		reader.run("SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED");
		reader.run("SET autocommit=1");
		witness.run("SET SESSION innodb_lock_wait_timeout=1");
		holder->run("SET SESSION innodb_lock_wait_timeout=2");
		const auto mark = [&](std::string_view stage, const std::string& detail) {
			CHECK(std::this_thread::get_id() == driver);
			const auto us = std::chrono::duration_cast<std::chrono::microseconds>(Clock::now() - started).count();
			std::cerr << fmt::format("[handoff] seq={} us={} guid={} epoch={} owner={} stage={} {}\n",
			                         ++seq, us, id, epoch, g_dispatcher.isDispatcherThread(), stage, detail) << std::flush;
		};
		mark("sessions", fmt::format("engine={} db_epoch={} holder={} reader={} witness={}",
		                             engineId, connectionEpoch, holderId, readerId, witnessId));
		auto identities = [&] {
			CHECK(holder->session() == holderId && reader.session() == readerId && witness.session() == witnessId);
			CHECK(queryNumber("SELECT CONNECTION_ID() AS value") == engineId);
			CHECK(Database::getInstance().connectionGeneration() == connectionEpoch);
		};
		struct Image {
			Position pos;
			PersistedState values;
		};
		const auto describe = [](const Image& v) {
			return fmt::format("{},{},{}/{}/{}/{}/{}", v.pos.getX(), v.pos.getY(), v.pos.getZ(),
			                   v.values.experience, v.values.bankBalance, v.values.storage, v.values.coins);
		};
		const auto memory = [](Player& p) {
			return Image{p.getLoginPosition(), {p.getExperience(), p.getBankBalance(),
			             p.getStorageValue(STORAGE_KEY).value_or(0), p.getItemTypeCount(ITEM_GOLD_COIN)}};
		};
		auto compare = [&](std::string_view stage, const Image& expected, const Image& seen) {
			mark(stage, fmt::format("expected={} actual={}", describe(expected), describe(seen)));
			CHECK(expected.pos == seen.pos && sameState(expected.values, seen.values));
		};
		auto verifySql = [&](std::string_view stage, const Image& expected) {
			const auto row = reader.readOne(fmt::format(
			    "SELECT CONNECTION_ID(),posx,posy,posz,experience,balance,"
			    "COALESCE((SELECT `value` FROM player_storage WHERE player_id=p.id AND `key`={}),0),"
			    "COALESCE((SELECT SUM(`count`) FROM player_items WHERE player_id=p.id AND itemtype={}),0),"
			    "(SELECT COUNT(*) FROM player_save_async_pending WHERE guid=p.id) FROM players p WHERE id={}",
			    STORAGE_KEY, static_cast<uint32_t>(ITEM_GOLD_COIN), id));
			CHECK(row.size() == 9 && std::stoull(row[0]) == readerId);
			const auto seen = fmt::format("{},{},{}/{}/{}/{}/{}", row[1],row[2],row[3],row[4],row[5],row[6],row[7]);
			mark(stage, fmt::format("reader={} expected={} actual={} wal={}", row[0], describe(expected), seen, row[8]));
			CHECK(seen == describe(expected) && row[8] == "0");
		};
		auto lockCheck = [&](std::string_view stage, bool blocked) {
			const auto error = witness.probePlayer(id);
			mark(stage, fmt::format("witness={} holder={} errno={}", witnessId, holderId, error));
			CHECK(blocked ? RowEvidence::blocked(error) : error == 0);
			identities();
		};
		execSql(fmt::format("INSERT INTO players (id,name,account_id,town_id,conditions,posx,posy,posz,experience,balance) "
		                    "VALUES ({},'HandoffTest',{},1,'',111,112,7,0,123)", id, ACCOUNT_ID));
		Image prior{Position(111,112,7), {0,123,0,0}};
		verifySql("seed", prior);
		// Separate positive witness for rollback. The worker is not admitted yet.
		holder->run("START TRANSACTION");
		holder->run(fmt::format("UPDATE players SET posx=555 WHERE id={}", id));
		const auto own = holder->readOne(fmt::format("SELECT posx FROM players WHERE id={} FOR UPDATE", id));
		mark("private-write", fmt::format("holder={} expected_x=555 actual_x={}", holderId, own.at(0)));
		CHECK(own.at(0) == "555");
		lockCheck("private-locked", true);
		verifySql("private-hidden", prior);
		holder->run("ROLLBACK");
		lockCheck("rollback-free", false);
		verifySql("rollback-checked", prior);
		std::string previousGeneration;
		uint32_t previousRuntime = 0;
		for (epoch = 1; epoch <= 2; ++epoch) {
			// Distinct connections prevent an old lock-graph entry being
			// mistaken for this epoch's holder on a cached MariaDB read.
			const auto oldHolder = holderId;
			holder = std::make_unique<TestConnection>();
			holderId = holder->session();
			CHECK(holderId != oldHolder && holderId != readerId && holderId != witnessId && holderId != engineId);
			holder->run("SET SESSION innodb_lock_wait_timeout=2");
			mark("epoch-open", fmt::format("holder={} engine={} db_epoch={}", holderId, engineId, connectionEpoch));
			auto session = std::make_shared<Player>(nullptr);
			SaveManagerTestAccess::Watch job;
			Image target{};
			std::string generation;
			const auto observePending = [&](std::string_view stage, bool expected) {
				CHECK(g_dispatcher.isDispatcherThread());
				const bool direct = g_saveManager.hasPendingPlayerSave(id);
				const bool opaque = !flushed(id);
				mark(stage, fmt::format("expected={} direct={} opaque={} quarantine={} generation={}",
				                        expected, direct, opaque, g_saveManager.hasFailedRecovery(id), generation));
				CHECK(direct == expected && opaque == expected && !g_saveManager.hasFailedRecovery(id));
			};
			dispatch([&] {
				CHECK(IOLoginData::loadPlayerById(session.get(), id));
				session->setID();
				CHECK(session->getGUID() == id && session->getID() != previousRuntime);
				previousRuntime = session->getID();
				compare("new-owner", prior, memory(*session));
				observePending("idle", false);
			});
			holder->run("START TRANSACTION");
			holder->run(fmt::format("SELECT id FROM players WHERE id={} FOR UPDATE", id));
			lockCheck("locked", true);
			dispatch([&] {
				const Position selected(200 + epoch, 300 + epoch, 7);
				session->setLoginPosition(selected);
				target = Image{selected, mutate(*session, 10 + epoch)};
				mark("submit", fmt::format("runtime={} target={}", session->getID(), describe(target)));
				CHECK(orderedSave(*session));
				job.capture(id);
				CHECK(job.snapshot && job.completion.valid() && job.ack);
				generation = diagnosticGeneration(job.snapshot->walHeader);
				mark("admitted", fmt::format("generation={} worker_wal={}", generation, job.workerWal));
				CHECK(generation != "none" && generation != "invalid" && !generation.empty());
				CHECK(previousGeneration.empty() || std::stoull(generation) > std::stoull(previousGeneration));
				previousGeneration = generation;
				// This later RAM-only edit must never leak into the admitted snapshot.
				session->setLoginPosition(Position(410 + epoch, 420 + epoch, 6));
				session->setBankBalance(70000 + epoch);
				mark("ram-only", fmt::format("runtime={} actual={}", session->getID(), describe(memory(*session))));
			});
			std::weak_ptr<Player> retired = session;
			session.reset();
			mark("retired", fmt::format("expired={}", retired.expired()));
			CHECK(retired.expired());
			const auto* graph = std::getenv("TFS_TEST_HANDOFF_LOCK_GRAPH");
			if (graph && std::string_view(graph) == "1") {
				// Disposable MariaDB only. Scope the wait to this fixture's holder.
				const auto request = fmt::format("SELECT `id` FROM `players` WHERE `id`={} FOR UPDATE", id);
				const auto lookup = fmt::format(
				    "SELECT COUNT(*),COALESCE(MIN(ID),0) FROM information_schema.PROCESSLIST "
				    "WHERE DB=DATABASE() AND ID NOT IN ({},{},{},{}) AND BINARY INFO=BINARY '{}'",
				    engineId, holderId, readerId, witnessId, request);
				bool sampled = false;
				const auto graphStart = Clock::now();
				const auto deadline = graphStart + milliseconds(2000);
				uint32_t polls = 0;
				uint64_t waiter = 0;
				do {
					++polls;
					const auto row = reader.readOne(fmt::format(
					    "SELECT COUNT(DISTINCT r.trx_mysql_thread_id),COALESCE(MIN(r.trx_mysql_thread_id),0) "
					    "FROM information_schema.INNODB_LOCK_WAITS w "
					    "JOIN information_schema.INNODB_TRX r ON r.trx_id=w.requesting_trx_id "
					    "JOIN information_schema.INNODB_TRX b ON b.trx_id=w.blocking_trx_id "
					    "WHERE b.trx_mysql_thread_id={} AND r.trx_mysql_thread_id<>{}", holderId, witnessId));
					CHECK(row.at(0) == "0" || row.at(0) == "1");
					waiter = std::stoull(row.at(1));
					// One independent mid-window request sample on slow paths. Never counts as an edge.
					if (!waiter && !sampled && Clock::now() - graphStart >= milliseconds(500) && Clock::now() < deadline) {
						sampled = true;
						const auto sample = reader.readOne(lookup);
						std::cerr << fmt::format(
						    "[waitdiag] epoch={} generation={} holder={} stage=mid elapsed_us={} matches={} candidate={}\n",
						    epoch, generation, holderId,
						    std::chrono::duration_cast<std::chrono::microseconds>(Clock::now() - graphStart).count(),
						    sample.at(0), sample.at(1)) << std::flush;
					}
					if (!waiter) {
						// MariaDB 10.11/11.4 trx0i_s.cc requires >100 ms idle since the last
						// shared cache read. Keep the first poll immediate and the same deadline.
						std::this_thread::sleep_until(std::min(deadline, Clock::now() + milliseconds(150)));
					}
				} while (!waiter && Clock::now() < deadline);
				const auto graphEnd = Clock::now();
				mark("wait-edge", fmt::format("waiter={} holder={}", waiter, holderId));
				// Freeze the original verdict. No extra graph poll, dispatcher pump or unlock.
				// The worker uses the quoted statement without NOWAIT. The other fixture sessions are excluded.
				// Compare on the server. Never print INFO, trx_query, lock_data or identities of unrelated sessions.
				auto traceGraph = [&](std::string_view stage, const std::string& detail) {
					std::cerr << fmt::format(
					    "[waitdiag] seq={} us={} guid={} epoch={} generation={} holder={} reader={} stage={} {}\n",
					    seq, std::chrono::duration_cast<std::chrono::microseconds>(Clock::now() - started).count(),
					    id, epoch, generation, holderId, readerId, stage, detail) << std::flush;
				};
				traceGraph("frozen", fmt::format("polls={} elapsed_us={} waiter={} worker_wal={} ack={} result={}",
				    polls, std::chrono::duration_cast<std::chrono::microseconds>(graphEnd - graphStart).count(),
				    waiter, job.workerWal, job.ack->load(std::memory_order_acquire), job.result()));
				const auto matches = reader.readOne(lookup);
				const auto candidate = std::stoull(matches.at(1));
				traceGraph("request", fmt::format("matches={} candidate={}", matches.at(0), candidate));
				const auto trx = reader.readOne(fmt::format(
				    "SELECT COALESCE(MAX(IF(trx_mysql_thread_id={} AND trx_mysql_thread_id<>0,trx_id,NULL)),'0'),"
				    "COALESCE(MAX(IF(trx_mysql_thread_id={} AND trx_mysql_thread_id<>0,trx_id,NULL)),'0'),"
				    "COUNT(IF(trx_mysql_thread_id={} AND trx_mysql_thread_id<>0 AND trx_state='LOCK WAIT',1,NULL)),"
				    "COUNT(IF(trx_mysql_thread_id={} AND trx_mysql_thread_id<>0 AND trx_requested_lock_id IS NOT NULL,1,NULL)),"
				    "COUNT(IF(trx_mysql_thread_id<>0 AND BINARY trx_query=BINARY '{}',1,NULL)) FROM information_schema.INNODB_TRX",
				    holderId, candidate, candidate, candidate, request));
				traceGraph("transactions", fmt::format("holder_trx={} request_trx={} waiting={} requested={} exact={}",
				    trx.at(0), trx.at(1), trx.at(2), trx.at(3), trx.at(4)));
				const auto edges = reader.readOne(fmt::format(
				    "SELECT COUNT(*),COUNT(IF(blocking_trx_id='{}',1,NULL)),"
				    "COUNT(IF(blocking_trx_id='{}' AND requesting_trx_id='{}',1,NULL)) "
				    "FROM information_schema.INNODB_LOCK_WAITS",
				    std::stoull(trx.at(0)), std::stoull(trx.at(0)), std::stoull(trx.at(1))));
				traceGraph("raw", fmt::format("total={} by_holder={} pair={} ack={} result={}",
				    edges.at(0), edges.at(1), edges.at(2), job.ack->load(std::memory_order_acquire), job.result()));
				if (!waiter) {
					const auto error = witness.probePlayer(id);
					traceGraph("failed-check", fmt::format("witness={} errno={} holder_now={} reader_now={}",
					    witnessId, error, holder->session(), reader.session()));
				}
				CHECK(waiter && waiter != engineId && waiter != holderId && waiter != readerId && waiter != witnessId);
				CHECK(graphEnd <= deadline && matches.at(0) == "1" && candidate == waiter);
			} else {
				mark("wait-edge", "waiter=unobserved");
			}
			lockCheck("pre-release", true);
			verifySql("old-only", prior);
			dispatch([&] {
				observePending("before-release", true);
				job.reportState(id, "handoff-before-release", msSince(started));
				CHECK(job.waitingForRow(id));
			});
			mark("release-start", fmt::format("holder={} generation={}", holderId, generation));
			holder->run("ROLLBACK");
			mark("release-return", fmt::format("holder={}", holderId));
			// The driver does not run the reactor between release and the future.
			// The worker queues its callback before fulfilling this shared future.
			const auto ready = job.completion.wait_for(milliseconds(10000)) == std::future_status::ready;
			mark("future", fmt::format("ready={} ack={} generation={} result={}", ready,
			     job.ack->load(std::memory_order_acquire), generation, job.result()));
			CHECK(ready && job.ack->load(std::memory_order_acquire));
			CHECK(job.result() == "committed wal_failed=false");
			verifySql("before-callback-pump", target);
			lockCheck("free-after-worker", false);
			// The marker is queued after the worker's callback. No direct reads of
			// manager containers outside the dispatcher in this added scenario.
			dispatch([&] {
				observePending("owner-after-pump", false);
				job.checkCommitted(id);
				job.reportState(id, "handoff-after-pump", msSince(started));
				Player fresh(nullptr);
				CHECK(IOLoginData::loadPlayerById(&fresh, id) && fresh.getGUID() == id);
				compare("reloaded", target, memory(fresh));
			});
			verifySql("committed", target);
			prior = target;
		}
		std::cerr << "[handoff] complete epochs=2\n";
	}

	// 2. The player's own flush is in flight and holds its `players` row while it
	//    waits on another lock (a slow statement): a newer save of the same
	//    player must not queue behind that transaction on the dispatcher.
	{
		std::cout << "[wal-blocking] save behind the player's own in-flight flush\n";
		auto online = makeOnlinePlayer(PLAYER_SELF);
		PersistedState expected;
		auto childLock = std::make_unique<RowLockHolder>(
		    fmt::format("SELECT * FROM `player_storage` WHERE `player_id`={} AND `key`={} FOR UPDATE", PLAYER_SELF,
		                STORAGE_KEY));
		dispatch([&] {
			mutate(*online, 3);
			CHECK(orderedSave(*online));
		});
		// The worker has updated `players` and now waits for the storage row:
		// proven by polling, from another session, until that row is locked.
		CHECK(waitForFlushHoldingRow(PLAYER_SELF, milliseconds(10000)));
		CHECK(!flushed(PLAYER_SELF));

		bool queued = false;
		const double coalescedMs = timedDispatch([&] {
			expected = mutate(*online, 4);
			queued = orderedSave(*online);
		});
		report("save cycle save behind the in-flight flush", coalescedMs);
		CHECK(queued);
		CHECK(coalescedMs < DISPATCHER_BUDGET.count());

#ifdef TFS_SAVE_MANAGER_NOWAIT
		// savePlayer() (Supply Stash, Forge, Daily Reward) needs a durable WAL:
		// refused at once, nothing quarantined, the queued state untouched.
		SaveManager::DurableSaveResult stash{};
		const double stashMs = timedDispatch([&] { stash = g_saveManager.savePlayerDurable(online.get()); });
		report("savePlayer (durable) behind the in-flight flush", stashMs);
		CHECK(stash == SaveManager::DurableSaveResult::Busy);
		CHECK(stashMs < DISPATCHER_BUDGET.count());
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_SELF));

		// player:save() needs the WAL durable now: it reports failure at once
		// (nothing written, nothing quarantined) instead of waiting.
		SaveManager::SyncSaveResult durable{};
		const double durableMs = timedDispatch([&] { durable = g_saveManager.savePlayerSyncResult(online.get()); });
		report("player:save() behind the in-flight flush", durableMs);
		CHECK(durable == SaveManager::SyncSaveResult::Failed);
		CHECK(durableMs < DISPATCHER_BUDGET.count());
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_SELF));

		// Logout accepts the ordered queue.
		SaveManager::SyncSaveResult logout{};
		const double logoutMs = timedDispatch([&] {
			expected = mutate(*online, 5);
			logout = g_saveManager.savePlayerSyncResult(online.get(), true);
		});
		report("logout save behind the in-flight flush", logoutMs);
		CHECK(logout == SaveManager::SyncSaveResult::AwaitingWal);
		CHECK(!SaveManager::confirmed(logout));
		CHECK(logoutMs < DISPATCHER_BUDGET.count());
#endif

		const double latency = worstDispatcherLatency(milliseconds(300));
		report("worst dispatcher task latency while the flush is blocked", latency);
		CHECK(latency < DISPATCHER_BUDGET.count());

		BarrierProbe relogin;
		dispatch([&] { relogin.attach(PLAYER_SELF); });
		childLock->release();
		CHECK(pumpUntil([&] { return relogin.fired.load(); }, milliseconds(10000)));
		CHECK(relogin.drained.load());
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_SELF));
		CHECK(walRows(PLAYER_SELF) == 0);
		CHECK(sameState(expected, loadAsNewSession(PLAYER_SELF)));
	}

#ifdef TFS_SAVE_MANAGER_NOWAIT
	// 3. Durable save and logout with the row locked and nothing in flight.
	{
		std::cout << "[wal-blocking] durable save and logout with the row locked\n";
		auto online = makeOnlinePlayer(PLAYER_DURABLE);
		const PersistedState before = loadAsNewSession(PLAYER_DURABLE);
		PersistedState expected;
		auto lock = std::make_unique<RowLockHolder>(PLAYER_DURABLE);

		SaveManager::SyncSaveResult durable{};
		const double durableMs = timedDispatch([&] {
			mutate(*online, 6);
			durable = g_saveManager.savePlayerSyncResult(online.get());
		});
		report("player:save(), row locked", durableMs);
		CHECK(durable == SaveManager::SyncSaveResult::Failed);
		CHECK(durableMs < DISPATCHER_BUDGET.count());
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_DURABLE));
		CHECK(!g_saveManager.hasPendingPlayerSave(PLAYER_DURABLE));
		CHECK(walRows(PLAYER_DURABLE) == 0);

		SaveManager::SyncSaveResult logout{};
		BarrierProbe relogin;
		const double logoutMs = timedDispatch([&] {
			expected = mutate(*online, 7);
			logout = g_saveManager.savePlayerSyncResult(online.get(), true);
			relogin.attach(PLAYER_DURABLE);
		});
		report("logout save, row locked", logoutMs);
		CHECK(logout == SaveManager::SyncSaveResult::AwaitingWal);
		CHECK(!SaveManager::confirmed(logout));
		CHECK(logoutMs < DISPATCHER_BUDGET.count());
		online.reset(); // the session is gone; the snapshot is self-contained

		// Relogin waits for the queued save; it never loads the stale row.
		CHECK(!pumpUntil([&] { return relogin.fired.load(); }, milliseconds(300)));
		CHECK(sameState(before, loadAsNewSession(PLAYER_DURABLE)));
		lock->release();
		CHECK(pumpUntil([&] { return relogin.fired.load(); }, milliseconds(10000)));
		CHECK(relogin.drained.load());
		CHECK(sameState(expected, loadAsNewSession(PLAYER_DURABLE)));
	}
#endif

	// 4. A save cycle of many players while one row is locked: queuing them all
	//    costs the dispatcher the same as with no lock at all.
	{
		std::cout << "[wal-blocking] many saves, one row locked\n";
		std::vector<std::shared_ptr<Player>> players;
		std::vector<PersistedState> expected(MASS_COUNT);
		for (uint32_t i = 0; i < MASS_COUNT; ++i) {
			players.push_back(makeOnlinePlayer(MASS_FIRST + i));
		}
		const double freeMs = timedDispatch([&] {
			for (uint32_t i = 0; i < MASS_COUNT; ++i) {
				mutate(*players[i], 100 + i);
				CHECK(orderedSave(*players[i]));
			}
		});
		CHECK(pumpUntil([&] {
			for (uint32_t i = 0; i < MASS_COUNT; ++i) {
				if (!flushed(MASS_FIRST + i)) {
					return false;
				}
			}
			return true;
		}, milliseconds(20000)));
		report(fmt::format("queue {} saves, no lock", MASS_COUNT), freeMs);

		auto lock = std::make_unique<RowLockHolder>(MASS_FIRST);
		// Each save is timed on its own: a lock wait shows up as one save that
		// lasts the whole lock wait timeout. The totals of the two loops are not
		// compared, because both depend on commit (fsync) latency, which varies
		// between runs by more than the budget.
		double slowestMs = 0.0;
		const double lockedMs = timedDispatch([&] {
			for (uint32_t i = 0; i < MASS_COUNT; ++i) {
				expected[i] = mutate(*players[i], 200 + i);
				const auto saveStart = std::chrono::steady_clock::now();
				CHECK(orderedSave(*players[i]));
				slowestMs = std::max(slowestMs, std::chrono::duration<double, std::milli>(
				                                    std::chrono::steady_clock::now() - saveStart).count());
			}
		});
		report(fmt::format("queue {} saves, first row locked", MASS_COUNT), lockedMs);
		report(fmt::format("slowest of {} saves, first row locked", MASS_COUNT), slowestMs);
		CHECK(slowestMs < DISPATCHER_BUDGET.count());
		// Every other player commits while the first row is still locked
		// (one worker waits for it, the other carries on).
		CHECK(pumpUntil([&] {
			for (uint32_t i = 1; i < MASS_COUNT; ++i) {
				if (!flushed(MASS_FIRST + i)) {
					return false;
				}
			}
			return true;
		}, milliseconds(20000)));
		CHECK(!flushed(MASS_FIRST));
		lock->release();
		CHECK(pumpUntil([] { return flushed(MASS_FIRST); }, milliseconds(10000)));
		for (uint32_t i = 0; i < MASS_COUNT; ++i) {
			CHECK(!g_saveManager.hasFailedRecovery(MASS_FIRST + i));
			CHECK(sameState(expected[i], loadAsNewSession(MASS_FIRST + i)));
		}
	}

	// 5. Shutdown with a deferred save still pending: the drain waits for the
	//    worker to write the WAL and the snapshot, and only then reports success.
	{
		std::cout << "[wal-blocking] shutdown with a deferred save\n";
		auto online = makeOnlinePlayer(PLAYER_SHUTDOWN);
		PersistedState expected;
		auto lock = std::make_unique<RowLockHolder>(PLAYER_SHUTDOWN);
		dispatch([&] {
			expected = mutate(*online, 8);
			CHECK(orderedSave(*online));
		});
		auto releaser = lock->releaseAfter(milliseconds(800));
		bool drained = false;
		const auto start = Clock::now();
		dispatch([&] { drained = g_saveManager.drainForShutdown(); });
		const double elapsed = msSince(start);
		releaser.join();
		report("shutdown drain with a deferred save", elapsed);
		CHECK(drained);
		CHECK(elapsed >= 700);
		CHECK(pumpUntil([] { return flushed(PLAYER_SHUTDOWN); }, milliseconds(5000)));
		CHECK(sameState(expected, loadAsNewSession(PLAYER_SHUTDOWN)));
	}

	// 6. Crash before the deferred WAL is durable: recovery finds the previous
	//    whole state (never a partial one), and the save completes if the
	//    process survives after all.
	{
		std::cout << "[wal-blocking] crash before the deferred WAL is written\n";
		auto online = makeOnlinePlayer(PLAYER_CRASH);
		const PersistedState committed = loadAsNewSession(PLAYER_CRASH);
		PersistedState expected;
		auto lock = std::make_unique<RowLockHolder>(PLAYER_CRASH);
		WorkerGate workers; // the "crashed" process never runs its save
		const double saveMs = timedDispatch([&] {
			expected = mutate(*online, 9);
			CHECK(orderedSave(*online));
		});
		CHECK(saveMs < DISPATCHER_BUDGET.count());
		CHECK(walRows(PLAYER_CRASH) == 0);
		lock->release();
		dispatch([&] {
			SaveManager restarted;
			CHECK(restarted.recoverPendingFlushes());
			CHECK(!restarted.hasFailedRecovery(PLAYER_CRASH));
		});
		CHECK(sameState(committed, loadAsNewSession(PLAYER_CRASH)));
		workers.open();
		CHECK(pumpUntil([] { return flushed(PLAYER_CRASH); }, milliseconds(5000)));
		CHECK(sameState(expected, loadAsNewSession(PLAYER_CRASH)));
	}

#ifdef TFS_SAVE_MANAGER_NOWAIT
	// 7. The worker cannot write the deferred WAL (the lock outlives every
	//    retry): exactly like a failed WAL write on the dispatcher, the player is
	//    quarantined, login is refused and the snapshot is kept on disk.
	{
		std::cout << "[wal-blocking] deferred WAL write fails\n";
		setWorkerLockWait(LOCK_WAIT_TIMEOUT_SECONDS);
		auto online = makeOnlinePlayer(PLAYER_WAL_FAIL);
		const PersistedState before = loadAsNewSession(PLAYER_WAL_FAIL);
		const auto emergency = std::filesystem::path("data/save-quarantine") / fmt::format("{}.sql", PLAYER_WAL_FAIL);
		std::filesystem::remove(emergency);
		auto lock = std::make_unique<RowLockHolder>(PLAYER_WAL_FAIL);
		BarrierProbe relogin;
		const double saveMs = timedDispatch([&] {
			mutate(*online, 10);
			CHECK(orderedSave(*online));
			relogin.attach(PLAYER_WAL_FAIL);
		});
		CHECK(saveMs < DISPATCHER_BUDGET.count());
		// A newer save waits behind it in RAM (no WAL yet). When the worker's WAL
		// write fails, that successor must not be dispatched past the failure, and
		// it is the snapshot kept on disk: it is the newest state.
		std::string newestBankBalance;
		dispatch([&] {
			mutate(*online, 11);
			newestBankBalance = std::to_string(online->getBankBalance());
			CHECK(orderedSave(*online));
		});
		const auto retries = milliseconds(1000 * (LOCK_WAIT_TIMEOUT_SECONDS * DBTransaction::TRANSACTION_MAX_ATTEMPTS + 10));
		CHECK(pumpUntil([&] { return relogin.fired.load(); }, retries));
		CHECK(!relogin.drained.load());
		CHECK(g_saveManager.hasFailedRecovery(PLAYER_WAL_FAIL));
		CHECK(!g_saveManager.hasPendingPlayerSave(PLAYER_WAL_FAIL));
		CHECK(std::filesystem::exists(emergency));
		{
			std::ifstream file(emergency, std::ios::binary);
			const std::string sql{std::istreambuf_iterator<char>(file), std::istreambuf_iterator<char>()};
			CHECK(sql.find(newestBankBalance) != std::string::npos); // 60011, the older one has 60010
		}
		lock->release();
		CHECK(walRows(PLAYER_WAL_FAIL) == 0);
		CHECK(sameState(before, loadAsNewSession(PLAYER_WAL_FAIL)));
		std::error_code ignored;
		std::filesystem::remove(emergency, ignored);
		std::filesystem::remove(emergency.parent_path(), ignored); // only if empty
	}

	// 8. Another client holds a gap lock on the WAL table (a REPEATABLE READ range
	//    read). No NOWAIT probe can see it: the WAL insert's wait is capped at the
	//    server's 1 s minimum, then the write moves to a worker.
	{
		std::cout << "[wal-blocking] gap lock on the WAL table\n";
		setWorkerLockWait(WORKER_LOCK_WAIT_SECONDS);
		auto online = makeOnlinePlayer(PLAYER_GAP);
		PersistedState expected;
		// REPEATABLE READ explicitly: under READ COMMITTED this read takes no gap lock and
		// the scenario would pass without testing anything.
		auto gap = std::make_unique<RowLockHolder>(fmt::format(
		    "SELECT * FROM `player_save_async_pending` WHERE `guid` BETWEEN {} AND {} FOR UPDATE", PLAYER_GAP, PLAYER_GAP),
		    "REPEATABLE READ");
		bool queued = false;
		const double saveMs = timedDispatch([&] {
			expected = mutate(*online, 14);
			queued = orderedSave(*online);
		});
		report("save cycle save, WAL gap locked by another client", saveMs);
		CHECK(queued);
		CHECK(saveMs < 1500.0); // the capped wait (1 s), never the session's lock wait timeout
		CHECK(saveMs >= 900.0); // the gap lock really blocked the insert (the capped wait ran)
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_GAP));
		CHECK(walRows(PLAYER_GAP) == 0); // the dispatcher's insert gave up; the worker waits
		gap->release();
		CHECK(pumpUntil([] { return flushed(PLAYER_GAP); }, milliseconds(10000)));
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_GAP));
		CHECK(sameState(expected, loadAsNewSession(PLAYER_GAP)));
	}

	// 9. Shutdown gives up (drain timeout): an accepted save still waiting in RAM
	//    behind the active flush is written to disk, never silently lost.
	{
		std::cout << "[wal-blocking] shutdown timeout keeps RAM-only saves\n";
		auto online = makeOnlinePlayer(PLAYER_VOLATILE);
		const auto emergency = std::filesystem::path("data/save-quarantine") / fmt::format("{}.sql", PLAYER_VOLATILE);
		std::filesystem::remove(emergency);
		{
			WorkerGate workers; // the active flush cannot finish before the "timeout"
			dispatch([&] {
				mutate(*online, 15);
				CHECK(orderedSave(*online));
				mutate(*online, 16);
				CHECK(orderedSave(*online)); // waits in RAM behind the active flush
				SaveManagerTestAccess::preserveVolatile("test-shutdown-timeout");
			});
			CHECK(g_saveManager.hasFailedRecovery(PLAYER_VOLATILE));
			CHECK(std::filesystem::exists(emergency));
			std::ifstream file(emergency, std::ios::binary);
			const std::string sql{std::istreambuf_iterator<char>(file), std::istreambuf_iterator<char>()};
			CHECK(sql.find(std::to_string(online->getBankBalance())) != std::string::npos);
		}
		// The active flush completes later: the same snapshot is not reported as lost.
		CHECK(pumpUntil([] { return flushed(PLAYER_VOLATILE); }, milliseconds(10000)));
		CHECK(std::filesystem::exists(emergency));
		std::error_code ignored;
		std::filesystem::remove(emergency, ignored);
		std::filesystem::remove(emergency.parent_path(), ignored); // only if empty
	}

	// 10. The READ COMMITTED decision belongs to one session. The dispatcher's connection
	//     dies while idle and the server now gives new sessions STATEMENT binlog: the
	//     reconnect (the idle ping in the next transaction) must not reuse the earlier ROW
	//     decision. Under STATEMENT, an InnoDB write at READ COMMITTED fails (1665).
	{
		std::cout << "[wal-blocking] isolation decision after a reconnect\n";
		TestConnection admin;
		bool logBin = false;
		std::string originalFormat;
		uint64_t connectionId = 0;
		uint64_t sessionBefore = 0;
		dispatch([&] {
			Database& db = Database::getInstance();
			if (auto result = db.storeQuery(
			        "SELECT @@GLOBAL.log_bin AS `b`, @@GLOBAL.binlog_format AS `f`, CONNECTION_ID() AS `id`")) {
				logBin = result->getNumber<uint32_t>("b") != 0;
				originalFormat = std::string(result->getString("f"));
				connectionId = result->getNumber<uint64_t>("id");
			}
			CHECK(db.readCommittedAllowed()); // ROW: the MySQL 8 default, cached for this session
			sessionBefore = db.connectionGeneration();
		});
		CHECK(connectionId != 0);
		if (!logBin) {
			// Without a binary log every session allows READ COMMITTED: nothing to tell apart.
			std::cout << "[wal-blocking] NOT RUN: binary log disabled on this server\n";
		} else {
			// New sessions only; restored before leaving the scenario, whatever happens.
			admin.run("SET GLOBAL binlog_format = 'STATEMENT'");
			CHECK(originalFormat == "ROW" || originalFormat == "MIXED");
			struct RestoreFormat
			{
				TestConnection& admin;
				std::string format; // the server's own value, read before the change
				~RestoreFormat() { admin.tryRun(fmt::format("SET GLOBAL binlog_format = '{}'", format)); }
			} restore{admin, originalFormat};
			admin.run(fmt::format("KILL {}", connectionId));
			// Past the idle threshold: the next statement pings first and reconnects.
			std::this_thread::sleep_for(std::chrono::seconds(31));
			bool began = false;
			bool wrote = false;
			unsigned writeError = 0;
			std::string sessionFormat;
			dispatch([&] {
				Database& db = Database::getInstance();
				began = db.beginTransaction(true);
				if (began) {
					wrote = db.executeQuery("DELETE FROM `player_save_async_pending` WHERE `guid` = 0");
					writeError = db.getLastErrno();
					if (auto result = db.storeQuery("SELECT @@SESSION.binlog_format AS `f`")) {
						sessionFormat = std::string(result->getString("f"));
					}
					db.rollback();
				}
				CHECK(db.connectionGeneration() != sessionBefore);
			});
			CHECK(began);
			CHECK(sessionFormat == "STATEMENT"); // the new session really is STATEMENT
			CHECK(wrote);                        // so the transaction must not be READ COMMITTED
			CHECK(writeError != 1665);
		}
	}

	// 11. A session setting is never moved onto a replacement session. The connection is
	//     killed while idle (under the ping threshold, so the SET itself meets the dead
	//     connection): the SET fails, the replacement session keeps the server default.
	//     Through executeQuery the SET would be replayed there and report success.
	{
		std::cout << "[wal-blocking] session setting not replayed after a reconnect\n";
		TestConnection admin;
		auto killDispatcherSession = [&] {
			uint64_t id = 0;
			dispatch([&] {
				if (auto result = Database::getInstance().storeQuery("SELECT CONNECTION_ID() AS `id`")) {
					id = result->getNumber<uint64_t>("id");
				}
			});
			CHECK(id != 0);
			admin.run(fmt::format("KILL {}", id));
		};
		uint32_t serverDefault = 0;
		dispatch([&] {
			if (auto result = Database::getInstance().storeQuery("SELECT @@GLOBAL.innodb_lock_wait_timeout AS `v`")) {
				serverDefault = result->getNumber<uint32_t>("v");
			}
		});
		CHECK(serverDefault > 1);

		killDispatcherSession();
		bool sessionSet = true;
		uint32_t after = 0;
		dispatch([&] {
			Database& db = Database::getInstance();
			const uint64_t before = db.connectionGeneration();
			sessionSet = db.executeSessionCommand("SET SESSION innodb_lock_wait_timeout = 1");
			CHECK(db.connectionGeneration() != before); // reconnected
			if (auto result = db.storeQuery("SELECT @@SESSION.innodb_lock_wait_timeout AS `v`")) {
				after = result->getNumber<uint32_t>("v");
			}
		});
		CHECK(!sessionSet);
		CHECK(after == serverDefault);

		// The capped WAL path on a fresh session still restores the default afterwards.
		auto online = makeOnlinePlayer(PLAYER_SELF);
		killDispatcherSession();
		dispatch([&] {
			mutate(*online, 11);
			(void)g_saveManager.savePlayerDurable(online.get());
			if (auto result = Database::getInstance().storeQuery("SELECT @@SESSION.innodb_lock_wait_timeout AS `v`")) {
				after = result->getNumber<uint32_t>("v");
			}
		});
		CHECK(after == serverDefault);
		CHECK(pumpUntil([] { return flushed(PLAYER_SELF); }, milliseconds(10000)));
	}

	// 12. Escaping without a connection (a snapshot captured during an outage) makes the
	//     server read back exactly the original bytes, like mysql_real_escape_string on
	//     this utf8mb4 connection: every byte value, and random binary and UTF-8 strings.
	//     (The literals may differ: the client library also escapes lead bytes of invalid
	//     UTF-8, which the server reads as the byte itself.)
	{
		std::cout << "[wal-blocking] offline escaping matches the server's escaping\n";
		std::vector<std::string> samples;
		std::string everyByte;
		for (int b = 0; b < 256; ++b) {
			everyByte.push_back(static_cast<char>(b));
		}
		samples.push_back(everyByte);
		samples.push_back("plain");
		samples.push_back("O'Brien \\ \"quoted\" \r\n\x1a end");
		samples.push_back("\xc3\xa1\xe2\x82\xac\xf0\x9f\x98\x80'\\"); // multibyte UTF-8 next to specials
		std::mt19937 rng(362);
		for (int i = 0; i < 2000; ++i) {
			std::string value(rng() % 64, '\0');
			for (char& c : value) {
				c = static_cast<char>(rng() % 256);
			}
			samples.push_back(std::move(value));
		}
		const auto toHex = [](std::string_view bytes) {
			std::string hex;
			for (const char c : bytes) {
				hex += fmt::format("{:02X}", static_cast<unsigned char>(c));
			}
			return hex;
		};
		size_t mismatches = 0;
		size_t literalDifferences = 0;
		dispatch([&] {
			Database& db = Database::getInstance();
			for (const std::string& value : samples) {
				const std::string offline = Database::escapeOffline(value);
				literalDifferences += offline != db.escapeBlob(value.data(), static_cast<uint32_t>(value.size())) ? 1 : 0;
				// _binary: the bytes as sent, never converted or validated as utf8mb4.
				auto result = db.storeQuery(fmt::format("SELECT HEX(_binary {}) AS `h`", offline));
				if (!result || std::string(result->getString("h")) != toHex(value)) {
					++mismatches;
				}
			}
		});
		std::cout << "[wal-blocking] offline escaping: samples=" << samples.size() << " read_back_mismatches="
		          << mismatches << " literal_differences=" << literalDifferences << "\n";
		CHECK(mismatches == 0);
	}

	// 13. Shutdown gives up while a worker has already committed a deferred WAL and is
	//     still waiting to apply it: that generation is durable (startup replays it), so
	//     it is neither written to an emergency file nor quarantined.
	{
		std::cout << "[wal-blocking] shutdown timeout with the worker WAL already committed\n";
		auto online = makeOnlinePlayer(PLAYER_SELF);
		const auto emergency = std::filesystem::path("data/save-quarantine") / fmt::format("{}.sql", PLAYER_SELF);
		std::filesystem::remove(emergency);
		auto childLock = std::make_unique<RowLockHolder>(
		    fmt::format("SELECT * FROM `player_storage` WHERE `player_id`={} AND `key`={} FOR UPDATE", PLAYER_SELF,
		                STORAGE_KEY));
		auto rowLock = std::make_unique<RowLockHolder>(PLAYER_SELF); // the dispatcher defers the WAL
		PersistedState expected;
		dispatch([&] {
			expected = mutate(*online, 13);
			CHECK(orderedSave(*online));
		});
		CHECK(walRows(PLAYER_SELF) == 0);
		rowLock->release(); // the worker commits the WAL, then waits for the storage row
		CHECK(pumpUntil([] { return walRows(PLAYER_SELF) > 0; }, milliseconds(10000)));
		CHECK(!flushed(PLAYER_SELF));
		GameWorlds owner, contender;
		owner.setCurrentWorld(61013);
		contender.setCurrentWorld(61013);
		std::string error;
		CHECK(owner.claimCurrentWorld(error));
		bool drained = true;
		dispatch([&] { drained = SaveManagerTestAccess::expireFinalDrain(); });
		CHECK(!drained);
		CHECK(!owner.releaseCurrentWorldClaim());
		CHECK(!contender.claimCurrentWorld(error));
#ifdef __linux__
		checkIndependentClaim(false);
#endif
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_SELF));
		CHECK(!std::filesystem::exists(emergency));
		childLock->release();
		CHECK(pumpUntil([] { return flushed(PLAYER_SELF); }, milliseconds(10000)));
		CHECK(!g_saveManager.hasFailedRecovery(PLAYER_SELF));
		CHECK(walRows(PLAYER_SELF) == 0);
		CHECK(sameState(expected, loadAsNewSession(PLAYER_SELF)));
		CHECK(!contender.claimCurrentWorld(error));
		g_threadPool.shutdown();
		CHECK(owner.releaseCurrentWorldClaim());
#ifdef __linux__
		checkIndependentClaim(true);
#endif
		CHECK(serverExitCode(true, drained) == 2); // join cannot repair the earlier timeout
		CHECK(contender.claimCurrentWorld(error));
		CHECK(contender.releaseCurrentWorldClaim());
	}
#endif
}

int main([[maybe_unused]] int argc, [[maybe_unused]] char** argv)
{
	if (!std::getenv("TFS_TEST_DB_NAME")) {
		std::cout << "[SKIP] TFS_TEST_DB_NAME is required for the real MySQL dispatcher blocking tests\n";
		return 77;
	}
#ifdef __linux__
	if (argc == 2 && (std::string_view(argv[1]) == "--probe-held" || std::string_view(argv[1]) == "--probe-free")) {
		return probeClaim(std::string_view(argv[1]) == "--probe-free");
	}
	if (argc == 2) {
		cutMode = argv[1];
		if (cutMode != "--cut-before" && cutMode != "--cut-after" &&
		    cutMode != "--replay-before" && cutMode != "--replay-after") {
			return EXIT_FAILURE;
		}
		alarm(45);
	}
#endif
	const int result = tfs::tests::run();
	return noWaitUnsupported && result == 0 ? 77 : result;
}
