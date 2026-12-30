// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.

#ifndef FS_OTSERV_H
#define FS_OTSERV_H

#include <cstdlib>

// Only a startup error should trigger the interactive Windows console prompt.
inline constexpr int SERVER_SHUTDOWN_INCOMPLETE = 2;
static_assert(SERVER_SHUTDOWN_INCOMPLETE != EXIT_SUCCESS && SERVER_SHUTDOWN_INCOMPLETE != EXIT_FAILURE);
inline constexpr int serverExitCode(bool started, bool clean) noexcept
{
	return !started ? EXIT_FAILURE : (clean ? EXIT_SUCCESS : SERVER_SHUTDOWN_INCOMPLETE);
}

void printServerVersion();
void printServerLinks();
int startServer();

#endif
