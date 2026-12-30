// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.
#include "../otpch.h"
#include "../save_manager.h"
#include "test_support.h"

#include <filesystem>
#include <fstream>
#include <iterator>

namespace fs = std::filesystem;

struct IsolatedFiles
{
	const fs::path original = fs::current_path();
	const fs::path root = fs::temp_directory_path() / ("angelion-wal-" +
	                      std::to_string(std::chrono::steady_clock::now().time_since_epoch().count()));
	IsolatedFiles()
	{
		CHECK(fs::create_directory(root));
		fs::current_path(root);
	}
	~IsolatedFiles()
	{
		std::error_code ignored;
		fs::current_path(original, ignored);
		fs::remove_all(root, ignored);
	}
};

static std::string contents(const fs::path& path)
{
	std::ifstream file(path, std::ios::binary);
	CHECK(file.good());
	return {std::istreambuf_iterator<char>(file), std::istreambuf_iterator<char>()};
}

struct SaveManagerTestAccess
{
	using Snapshot = IOLoginData::PlayerSaveSnapshot;
	static Snapshot snapshot(std::string marker)
	{
		Snapshot save;
		save.queries.push_back(std::move(marker));
		return save;
	}
	static void retain(SaveManager& manager, std::string marker)
	{
		manager.preserveRejectedSnapshot(7, snapshot(std::move(marker)));
		manager.failedRecoveryGuids.insert(7);
	}
	static void checkRetained(const SaveManager& manager)
	{
		CHECK(manager.hasFailedRecovery(7));
		CHECK(manager.retainedFailures.at(7).save.queries == std::vector<std::string>{"latest-C"});
	}
	using Source = SaveManager::RecoverySource;
	static Source source(const SaveManager& manager) { return manager.retainedFailures.at(7).source; }
	static void retry(SaveManager& manager) { manager.retryPendingExports(); }
	static void finishOlder(SaveManager& manager, bool pending, bool success)
	{
		auto active = std::make_shared<Snapshot>(snapshot("older-B"));
		active->walHeader = "'-- tfs-save:2:B'";
		manager.flushInFlight.insert(7);
		auto& entry = manager.activeFlushes.emplace(7, SaveManager::ActiveFlush{active, {}, false, false}).first->second;
		entry.walCommitted->store(true);
		if (pending) {
			auto queued = snapshot("older-queued");
			queued.walHeader = "'-- tfs-save:3:queued'";
			manager.pendingFlushes.emplace(7, SaveManager::PendingPlayerFlush{"test", std::move(queued), false, true});
		}
		const auto result = success ? IOLoginData::FlushResult::Committed : IOLoginData::FlushResult::Indeterminate;
		manager.onPlayerFlushed(7, result, active);
		manager.onPlayerFlushed(7, result, active); // late duplicate cannot consume the generation twice
		CHECK(!manager.hasPendingPlayerSave(7));
	}
	static void preparedOnly(SaveManager& manager)
	{
		auto candidate = snapshot("latest-C");
		candidate.walHeader = "'-- tfs-save:4:C'";
		manager.preserveRejectedSnapshot(7, std::move(candidate));
		manager.failedRecoveryGuids.insert(7);
	}
	static void late(SaveManager& manager, bool drain)
	{
		auto active = std::make_shared<Snapshot>(snapshot("active-A"));
		manager.flushInFlight.insert(7);
		manager.activeFlushes.emplace(7, SaveManager::ActiveFlush{active, {}, false, false});
		manager.pendingFlushes.emplace(7, SaveManager::PendingPlayerFlush{"test", snapshot("pending-B"), false, false});
		if (drain) {
			manager.preserveVolatileSnapshots("synthetic-timeout");
		}
		manager.onPlayerFlushed(7, IOLoginData::FlushResult::Indeterminate, active, false);
		CHECK(!manager.hasPendingPlayerSave(7));
	}
};

TEST_CASE(newest_failure_survives_both_a_late_completion_and_expired_drain)
{
	for (bool drain : {false, true}) {
		IsolatedFiles files;
		SaveManager manager;
		// A file in place of the directory makes the first attempt fail on all platforms.
		std::ofstream("data") << "busy";
		SaveManagerTestAccess::retain(manager, "latest-C");
		SaveManagerTestAccess::checkRetained(manager);
		CHECK(fs::remove("data"));
		SaveManagerTestAccess::late(manager, drain);
		SaveManagerTestAccess::checkRetained(manager);
		const auto text = contents("data/save-quarantine/7.sql");
		CHECK(text.find("latest-C;") != std::string::npos && text.find("pending-B") == std::string::npos);
	}
}

TEST_CASE(incomplete_and_conflicting_files_survive_retries)
{
	for (const auto* path : {"data/save-quarantine/7.tmp", "data/save-quarantine/7.sql"}) {
		IsolatedFiles files;
		fs::create_directories("data/save-quarantine");
		std::ofstream(path) << "evidence";
		SaveManager manager;
		SaveManagerTestAccess::retain(manager, "latest-C");
		SaveManagerTestAccess::late(manager, true);
		CHECK(contents(path) == "evidence");
		SaveManagerTestAccess::checkRetained(manager);
		CHECK(!fs::exists("data/save-quarantine/7.tmp") || !fs::exists("data/save-quarantine/7.sql"));
	}
}

TEST_CASE(worker_failure_without_a_newer_rejection_preserves_pending)
{
	IsolatedFiles files;
	SaveManager manager;
	SaveManagerTestAccess::late(manager, false);
	CHECK(manager.hasFailedRecovery(7));
	CHECK(contents("data/save-quarantine/7.sql").find("pending-B;") != std::string::npos);
}

TEST_CASE(confirmed_older_work_retries_only_the_failed_newer_export)
{
	using Access = SaveManagerTestAccess;
	for (bool pending : {false, true}) {
		for (bool success : {false, true}) {
			IsolatedFiles files;
			SaveManager manager;
			std::ofstream("data") << "unavailable";
			Access::preparedOnly(manager);
			CHECK(Access::source(manager) == Access::Source::RamOnly);
			CHECK(fs::remove("data"));
			Access::finishOlder(manager, pending, success);
			Access::checkRetained(manager);
			CHECK(Access::source(manager) == Access::Source::FileVerified);
			const auto text = contents("data/save-quarantine/7.sql");
			CHECK(text.find("latest-C;") != std::string::npos && text.find("older") == std::string::npos);
		}
	}
}

TEST_CASE(confirmed_generation_needs_no_emergency_export)
{
	using Access = SaveManagerTestAccess;
	for (bool pending : {false, true}) {
		IsolatedFiles files;
		SaveManager manager;
		Access::finishOlder(manager, pending, false);
		CHECK(manager.hasFailedRecovery(7));
		CHECK(Access::source(manager) == Access::Source::WalConfirmed);
		Access::retry(manager);
		CHECK(!fs::exists("data/save-quarantine/7.sql"));
	}
}

TEST_CASE(no_worker_retry_distinguishes_matching_and_conflicting_files)
{
	using Access = SaveManagerTestAccess;
	IsolatedFiles files;
	SaveManager manager;
	fs::create_directories("data/save-quarantine");
	const fs::path file = "data/save-quarantine/7.sql";
	std::ofstream(file) << "conflict";
	Access::preparedOnly(manager);
	Access::retry(manager);
	CHECK(Access::source(manager) == Access::Source::RamOnly && contents(file) == "conflict");
	CHECK(fs::remove(file));
	Access::retry(manager);
	CHECK(Access::source(manager) == Access::Source::FileVerified);
	SaveManager second;
	Access::preparedOnly(second);
	CHECK(Access::source(second) == Access::Source::FileVerified);
	CHECK(manager.hasFailedRecovery(7) && second.hasFailedRecovery(7));
}

TFS_TEST_MAIN()
