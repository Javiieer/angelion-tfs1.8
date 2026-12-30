#include "../otpch.h"
#include "disposable_player_qa.h"

// Bind only the GUID lookup used by findOwnerPlayer. This test does not
// log in, place a creature, or run a logout that could save over evidence.
struct CreatureUserdataCacheTestAccess
{
	uint32_t guid;
	explicit CreatureUserdataCacheTestAccess(const std::shared_ptr<Player>& player) : guid(player->getGUID())
	{
		std::unique_lock lock(g_game.playersMutex);
		CHECK(g_game.mappedPlayerGuids.emplace(guid, player).second);
	}
	~CreatureUserdataCacheTestAccess()
	{
		std::unique_lock lock(g_game.playersMutex);
		g_game.mappedPlayerGuids.erase(guid);
	}
};

namespace {
constexpr uint32_t RENT_HOME = 1, RENT_PROPERTY = 2;
constexpr uint32_t RENT_RESIDENT = 931011, RENT_LEADER = 931012, RENT_GUILD = 931013;
struct Scenario {
	uint32_t id;
	uint32_t recipient;
	uint32_t owner;
	uint32_t destination;
	const char* name;
	bool hall;
};

constexpr Scenario normal{9311, RENT_RESIDENT, RENT_RESIDENT, RENT_HOME, "Rent Home", false};
constexpr Scenario hall{9312, RENT_LEADER, RENT_GUILD, RENT_PROPERTY, "Rent Hall", true};

void attach(Houses& houses, const Scenario& sc)
{
	auto house = houses.addHouse(sc.id);
	house->setName(sc.name);
	house->setRent(500);
	house->setTownId(RENT_PROPERTY);
	house->setType(sc.hall ? HOUSE_TYPE_GUILDHALL : HOUSE_TYPE_NORMAL);
}

void checkState(const Scenario& sc, House& house, unsigned n)
{
	const auto sqlWarnings = queryNumber(fmt::format("SELECT warnings AS value FROM houses WHERE id={}", sc.id));
	std::cout << fmt::format("[rent-count] property={} owner={} warnings={} sql={} paid={} blocked={}\n",
	                         sc.id, house.getOwner(), house.getPayRentWarnings(), sqlWarnings,
	                         house.getPaidUntil(), house.isPersistenceBlocked()) << std::flush;
	CHECK(!house.isPersistenceBlocked() && house.getOwner() == sc.owner);
	CHECK(house.getPaidUntil() == 1 && house.getPayRentWarnings() == n);
	CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM houses WHERE id={} AND owner={} "
	                              "AND paid=1 AND warnings={}", sc.id, sc.owner, n)) == 1);
	CHECK(queryNumber("SELECT COUNT(*) AS value FROM players WHERE (id=931011 AND balance=10) "
	                  "OR (id=931012 AND balance=9000) OR (id=931013 AND balance=100)") == 3);
	CHECK(queryNumber("SELECT COUNT(*) AS value FROM guilds WHERE id=931013 AND ownerid=931012 AND balance=10") == 1);
	CHECK(!g_saveManager.isPlayerPersistenceBusy(sc.recipient));
	CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_save_async_pending WHERE guid={}", sc.recipient)) == 0);
}

// Report every observation before failing the invariant. In particular, a
// live letter cannot substitute for a durable row or a freshly loaded item.
bool inspect(Player& player, const Scenario& sc, unsigned n, std::string_view phase)
{
	CHECK(player.getGUID() == sc.recipient);
	unsigned expectedParent = 0, loose = 0, elsewhere = 0;
	std::vector<std::string> texts, expected;
	for (unsigned i = 0; i < n; ++i) {
		expected.push_back(fmt::format("Warning! \nThe daily rent of 500 gold for your {} \"{}\" is payable. "
		                               "Have it within {} days or you will lose this {}.",
		                               sc.hall ? "guildhall" : "house", sc.name, 7 - i, sc.hall ? "guildhall" : "house"));
	}
	for (uint32_t town : {0u, RENT_HOME, RENT_PROPERTY}) {
		auto* locker = player.getDepotLocker(town);
		auto* inbox = player.getInbox(town);
		CHECK(locker && inbox && inbox->getRealParent() == locker);
		auto visit = [&](auto&& self, Container* current) -> void {
			for (const auto& item : current->getItemList()) {
				if (item->getID() == ITEM_LETTER_STAMPED) {
					CHECK(item->getRealParent() == current);
					if (current == inbox && town == sc.destination) {
						++expectedParent;
					} else if (current == locker) {
						++loose;
					} else {
						++elsewhere;
					}
					texts.emplace_back(item->getText());
					std::cout << fmt::format("[rent-parent] property={} phase={} town={} parent={} text={}\n",
					                         sc.id, phase, town, current->getID(), item->getText());
				}
				if (auto* child = item->getContainer()) { self(self, child); }
			}
		};
		visit(visit, locker);
	}
	std::sort(expected.begin(), expected.end());
	std::sort(texts.begin(), texts.end());
	const auto rows = queryNumber(fmt::format(
	    "SELECT COUNT(*) AS value FROM player_inboxitems WHERE player_id={} AND itemtype={} AND pid={}",
	    sc.recipient, static_cast<uint16_t>(ITEM_LETTER_STAMPED), sc.destination));
	uint64_t total = 0;
	for (const char* table : {"player_items", "player_inboxitems", "player_depotitems"}) {
		total += queryNumber(fmt::format("SELECT COUNT(*) AS value FROM {} WHERE player_id IN ({},{}) AND itemtype={}",
		                                 table, sc.recipient, RENT_GUILD, static_cast<uint16_t>(ITEM_LETTER_STAMPED)));
	}
	std::cout << fmt::format("[rent] property={} guid={} phase={} expected={} inbox={} loose={} other={} sql={} total={} text_ok={}\n",
	                         sc.id, sc.recipient, phase, n, expectedParent, loose, elsewhere, rows, total, texts == expected)
	          << std::flush;
	return expectedParent == n && loose == 0 && elsewhere == 0 && texts == expected && rows == n && total == n;
}

bool exercise(const Scenario& sc)
{
	Houses houses;
	attach(houses, sc);
	auto h = houses.getHouse(sc.id);
	CHECK(h && h->setOwner(sc.owner, false));
	h->setPaidUntil(1);
	h->setPayRentWarnings(0);
	checkState(sc, *h, 0);
	auto recipient = std::make_shared<Player>(nullptr);
	CHECK(IOLoginData::loadPlayerById(recipient.get(), sc.recipient));
	CHECK(inspect(*recipient, sc, 0, "seed"));
	bool ok = true;
	{
		CreatureUserdataCacheTestAccess lookup(recipient);
		CHECK(g_game.getPlayerByGUID(sc.recipient) == recipient);
		// User variables survive rollback. Require proof that updateRent had
		// already advanced the row inside this transaction before the fault.
		execSql("SET @rent_seen=0");
		execSql(fmt::format("CREATE TRIGGER rent_test_fail BEFORE UPDATE ON players FOR EACH ROW BEGIN "
		                    "SET @rent_seen=(SELECT warnings FROM houses WHERE id={}); "
		                    "SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='synthetic rent failure'; END", sc.id));
		houses.payHouses(RENTPERIOD_DAILY);
		execSql("DROP TRIGGER rent_test_fail");
		CHECK(queryNumber("SELECT @rent_seen AS value") == 1);
		checkState(sc, *h, 0);
		CHECK(inspect(*recipient, sc, 0, "rolled-back"));

		houses.payHouses(RENTPERIOD_DAILY);
		checkState(sc, *h, 1);
		ok &= inspect(*recipient, sc, 1, "retried");
	}
	recipient.reset();
	CHECK(!g_game.getPlayerByGUID(sc.recipient));
	{
		Player cold(nullptr);
		CHECK(IOLoginData::loadPlayerById(&cold, sc.recipient));
		ok &= inspect(cold, sc, 1, "first-load");
		CHECK(g_saveManager.savePlayerSync(&cold));
		checkState(sc, *h, 1);
	}
	{
		Player again(nullptr);
		CHECK(IOLoginData::loadPlayerById(&again, sc.recipient));
		ok &= inspect(again, sc, 1, "second-load");
	}
	// Still overdue. This is a distinct rent pass, not a replay of the
	// transaction. Exercise the real offline lookup and the next warning.
	houses.payHouses(RENTPERIOD_DAILY);
	checkState(sc, *h, 2);
	Player offline(nullptr);
	CHECK(IOLoginData::loadPlayerById(&offline, sc.recipient));
	ok &= inspect(offline, sc, 2, "offline");
	return ok;
}
} // namespace

TEST_CASE(rent_notice_survives_atomic_retry_and_reload)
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
	for (uint32_t id : {RENT_HOME, RENT_PROPERTY}) {
		auto town = std::make_shared<Town>(id);
		town->setTemplePos(Position(100, 100, 7));
		CHECK(g_game.map.towns.addTown(id, town));
	}
	g_dispatcher.start();
	g_threadPool.start(1);
	RuntimeGuard runtime;
	WorldEventsGuard world;
	dispatch([] {
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM houses") == 0);
		execSql("INSERT INTO accounts (id,name,password) VALUES (931001,'rent_fixture','x')");
		execSql("INSERT INTO players (id,name,account_id,town_id,balance,conditions) VALUES "
		        "(931011,'Rent Resident',931001,1,10,''),(931012,'Rent Leader',931001,1,9000,''),"
		        "(931013,'Rent Decoy',931001,1,100,'')");
		execSql("INSERT INTO guilds (id,name,ownerid,creationdata,balance) VALUES (931013,'Rent Guild',931012,1,10)");
		execSql("INSERT INTO houses (id,owner,type,paid,warnings,name,rent,town_id,size,beds) VALUES "
		        "(9311,931011,'1',1,0,'Rent Home',500,2,1,0),(9312,931013,'2',1,0,'Rent Hall',500,2,1,0)");
		const bool control = exercise(normal);
		const bool candidate = exercise(hall);
		auto restored = std::make_unique<Map>();
		attach(restored->houses, normal);
		attach(restored->houses, hall);
		CHECK(IOMapSerialize::loadHouses(restored.get()));
		for (const auto& sc : {normal, hall}) {
			auto h = restored->houses.getHouse(sc.id);
			CHECK(h && h->getType() == (sc.hall ? HOUSE_TYPE_GUILDHALL : HOUSE_TYPE_NORMAL));
			checkState(sc, *h, 2);
			Player finalPlayer(nullptr);
			CHECK(IOLoginData::loadPlayerById(&finalPlayer, sc.recipient));
			CHECK(inspect(finalPlayer, sc, 2, "restored"));
		}
		CHECK(control && candidate);
		std::cout << "[rent] both controls and persisted warnings verified\n";
	});
}

int main()
{
	if (!std::getenv("TFS_TEST_DB_NAME")) {
		std::cout << "[SKIP] disposable SQL fixture required\n";
		return 77;
	}
	return tfs::tests::run();
}
