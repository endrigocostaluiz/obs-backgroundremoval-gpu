// SPDX-FileCopyrightText: 2021-2026 Roy Shilkrot <roy.shil@gmail.com>
// SPDX-FileCopyrightText: 2023-2026 Kaito Udagawa <umireon@kaito.tokyo>
//
// SPDX-License-Identifier: GPL-3.0-or-later

#include <windows.h>
#include <delayimp.h>

#include <filesystem>
#include <string>

#include <obs-module.h>
#include "plugin-support.h"

extern "C" {

FARPROC WINAPI DelayLoadHook(unsigned dliNotify, PDelayLoadInfo pdli)
{
	if (dliNotify != dliNotePreLoadLibrary || std::string(pdli->szDll) != "onnxruntime.dll") {
		return NULL;
	}

	// The runtime DLLs live in a subfolder next to the plugin binary, wherever it is installed
	const char *modulePath = obs_get_module_binary_path(obs_current_module());
	const std::filesystem::path runtimeDir =
		std::filesystem::path(reinterpret_cast<const char8_t *>(modulePath)).parent_path() / PLUGIN_NAME;

	// Preload the bundled DirectML so ONNX Runtime does not pick the older System32 copy
	const std::filesystem::path directmlPath = (runtimeDir / "DirectML.dll").make_preferred();
	const std::filesystem::path ortPath = (runtimeDir / "onnxruntime.dll").make_preferred();

	if (!LoadLibraryExW(directmlPath.c_str(), NULL, LOAD_WITH_ALTERED_SEARCH_PATH)) {
		obs_log(LOG_WARNING, "Failed to load %ls (error %lu)", directmlPath.c_str(), GetLastError());
	}

	obs_log(LOG_INFO, "Loading %ls", ortPath.c_str());
	return (FARPROC)LoadLibraryExW(ortPath.c_str(), NULL, LOAD_WITH_ALTERED_SEARCH_PATH);
}

const PfnDliHook __pfnDliNotifyHook2 = DelayLoadHook;
}
