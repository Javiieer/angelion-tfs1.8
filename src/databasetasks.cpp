// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.

#include "otpch.h"

#include "databasetasks.h"

#include "tasks.h"
#include "shutdown_watchdog.h"

#include <chrono>

extern Dispatcher g_dispatcher;

void DatabaseTasks::start()
{
	ThreadHolder::start();
}

void DatabaseTasks::threadMain()
{
	while (true) {
		std::unique_lock<std::mutex> guard{taskLock};
		taskSignal.wait(guard, [this] { return getState() == THREAD_STATE_TERMINATED || !tasks.empty(); });

		if (tasks.empty()) {
			break;
		}

		DatabaseTask task = std::move(tasks.front());
		tasks.pop_front();
		++activeTasks;
		guard.unlock();

		runTask(task);

		guard.lock();
		--activeTasks;
		if (waitingForSql && !shutdown_watchdog::expired(shutdownWatchdogNowMs())) {
			shutdownWatchdogBeat(); // completed SQL, never a poll or a queued child
		}
		if (tasks.empty() && activeTasks == 0) {
			taskDoneSignal.notify_all();
		}
	}

	taskDoneSignal.notify_all();
}

bool DatabaseTasks::addTask(std::string query, std::function<void(DBResult_ptr, bool, uint64_t)> callback /* = nullptr*/,
                            bool store /* = false*/)
{
	bool signal = false;
	bool accepted = false;
	const size_t queryLength = query.size();
	{
		std::scoped_lock guard(taskLock);
		if (getState() == THREAD_STATE_RUNNING) {
			signal = tasks.empty();
			tasks.emplace_back(std::move(query), std::move(callback), store);
			accepted = true;
		}
	}

	if (!accepted) {
		noteCallbackFailure();
		// Dropping the task used to be completely silent: no log, no return value,
		// nothing for the caller to react to. Since logout and shutdown saves come
		// through here, that turned into player progress vanishing with no trace to
		// correlate against the report.
		//
		// Only metadata is logged. Queries carry account names, passwords, player
		// positions and other user data, so echoing even a truncated prefix into the
		// log would leak it to anyone who can read the log file.
		LOG_ERROR("[DatabaseTasks::addTask] Task rejected because the database worker is not running; "
		          "the query was NOT executed; query_length={}",
		          queryLength);
		return false;
	}

	if (signal) {
		taskSignal.notify_one();
	}
	return true;
}

void DatabaseTasks::runTask(const DatabaseTask& task)
{
	Database& database = Database::getInstance();
	bool success;
	DBResult_ptr result;
	if (task.store) {
		success = database.readCollection(task.query, result);
	} else {
		result = nullptr;
		success = database.executeQuery(task.query);
	}

	uint64_t affectedRows = database.getAffectedRows();

	if (!success) {
		noteCallbackFailure();
	}
	if (task.callback) {
		{
			std::scoped_lock guard(replies->lock);
			replies->ready.emplace_back(success, [=, callback = task.callback]() {
				callback(result, success, affectedRows);
			});
		}
		// A queued dispatcher task is only a wakeup. The shutdown barrier can claim
		// the same response first, even if this wakeup was rejected or never runs.
		if (!closing.load() && !g_dispatcher.addTask([weak = std::weak_ptr<Replies>(replies)] {
			    if (auto queue = weak.lock()) {
				    bool ok = true;
				    deliverOne(*queue, ok);
			    }
		    })) {
			LOG_ERROR("[DatabaseTasks] Dispatcher wakeup rejected; reply retained for shutdown.");
		}
	}
}

bool DatabaseTasks::deliverOne(Replies& replies, bool& ok)
{
	std::function<void()> callback;
	{
		std::scoped_lock guard(replies.lock);
		if (replies.cancelled || replies.ready.empty()) {
			return false;
		}
		auto& reply = replies.ready.front();
		ok &= reply.first;
		callback = std::move(reply.second);
		replies.ready.pop_front();
	}
	replies.delivering = true;
	try {
		callback();
	} catch (...) {
		ok = false;
		LOG_ERROR("[DatabaseTasks] SQL callback threw an exception.");
	}
	replies.delivering = false;
	return true;
}

bool DatabaseTasks::drainShutdownCallbacks(bool seal)
{
	if (!g_dispatcher.isDispatcherThread() || !closing.load() || replies->cancelled || deliveringCallback()) {
		return false;
	}
	// Never wait for a dispatcher task on the dispatcher. Run only SQL replies,
	// outside both locks. Bound follow-up generations, not the size of a batch.
	constexpr unsigned maxRounds = 32;
	shutdown_watchdog::Barrier budget;
	// Called with taskLock held. Accepted SQL still drains on the worker.
	// Unclaimed callbacks must not run later through an old dispatcher wakeup.
	auto timeout = [this] {
		stop();
		replies->cancelled = true;
		noteCallbackFailure();
		LOG_ERROR("[DatabaseTasks] Shutdown deadline reached. Pending replies cancelled.");
		return false;
	};
	bool ok = true;
	for (unsigned round = 0;; ++round) {
		size_t count;
		{
			std::unique_lock guard(taskLock);
			waitingForSql = true;
			const bool idle = taskDoneSignal.wait_for(guard, std::chrono::milliseconds(budget.remainingMs()),
			                                          [this] { return tasks.empty() && activeTasks == 0; });
			waitingForSql = false;
			if (!idle || shutdown_watchdog::expired(shutdownWatchdogNowMs())) {
				return timeout();
			}
			std::scoped_lock replyGuard(replies->lock);
			count = replies->ready.size();
			if (count == 0 || round == maxRounds) {
				if (seal || count != 0) {
					stop(); // same lock as admission, SQL queue already empty
				}
				if (count == 0) {
					break;
				}
				ok = false;
				LOG_ERROR("[DatabaseTasks] Callback chain exceeded shutdown limit; admission closed.");
			}
		}
		while (count--) {
			if (shutdown_watchdog::expired(shutdownWatchdogNowMs())) {
				std::scoped_lock guard(taskLock);
				return timeout();
			}
			if (!deliverOne(*replies, ok)) {
				ok = false;
				break;
			}
			if (shutdown_watchdog::expired(shutdownWatchdogNowMs())) {
				std::scoped_lock guard(taskLock);
				return timeout();
			}
			shutdownWatchdogBeat();
		}
	}
	if (!ok) {
		noteCallbackFailure();
	}
	return shutdownHealthy();
}

void DatabaseTasks::flush()
{
	std::unique_lock<std::mutex> guard{taskLock};
	taskDoneSignal.wait(guard, [this] { return tasks.empty() && activeTasks == 0; });
}

void DatabaseTasks::shutdown()
{
	{
		std::scoped_lock guard(taskLock);
		setState(THREAD_STATE_TERMINATED);
	}
	taskSignal.notify_all();
	flush();
}
