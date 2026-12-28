#include "GameModule.h"
#include "NativeBridge.h"
#include "NativeImports.h"

#include <windows.h>

#include <filesystem>
#include <string>

namespace fs = std::filesystem;

namespace
{
	bool PinBridgeModule()
	{
		HMODULE pinnedModule = nullptr;
		return GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_PIN, reinterpret_cast<LPCWSTR>(&PinBridgeModule), &pinnedModule) != FALSE;
	}

	std::string BuildLogPath()
	{
		char executable[MAX_PATH]{};
		if (GetModuleFileNameA(nullptr, executable, MAX_PATH) == 0)
			return "WitcherNativeBridge.log";

		fs::path path(executable);
		return (path.parent_path() / "WitcherNativeBridge.log").string();
	}

	// A game build the bridge can't bind to (a patch moved what it looks for): say so instead of letting the first
	// native that returns a string crash the game; nothing is hooked then
	void WarnUnsupportedBuild(const std::string& what)
	{
		const std::string text = "WitcherNativeBridge can't work with this version of The Witcher 3 (" +
			witcher_native_bridge::GameModule::Version() + "): " + what + ".\n\n"
			"Mods that use it (Witcher Online, W3Coop) are switched off for this session, so the game reports their "
			"scripts' missing functions. Update those mods for this game version, or remove them.";
		witcher_native_bridge::DebugLog("unsupported build: " + what);
		MessageBoxA(nullptr, text.c_str(), "WitcherNativeBridge", MB_OK | MB_ICONWARNING | MB_SETFOREGROUND | MB_TOPMOST);
	}

	DWORD WINAPI InitThreadProc(LPVOID)
	{
		witcher_native_bridge::InitLog(BuildLogPath());
		witcher_native_bridge::DebugLog("startup");

		if (!PinBridgeModule())
			witcher_native_bridge::DebugLog("warning: failed to pin bridge module");

		if (witcher_native_bridge::GameModule::Resolve())
		{
			witcher_native_bridge::DebugLog("host=" + witcher_native_bridge::GameModule::HostName() + " version=" + witcher_native_bridge::GameModule::Version());
		}
		else
		{
			witcher_native_bridge::DebugLog("failed to resolve host module");
			return 0;
		}

		if (!witcher_native_bridge::ResolveScriptApi())
		{
			witcher_native_bridge::DebugLog("script API signature resolution failed");
			WarnUnsupportedBuild("its script functions could not be found");
			return 0;
		}

		witcher_native_bridge::DebugLog("script API resolved");

		// (tests: WNB_TEST_UNSUPPORTED=1 takes the unsupported-build path on a supported game)
		char testFlag[8]{};
		if (GetEnvironmentVariableA("WNB_TEST_UNSUPPORTED", testFlag, sizeof(testFlag)) > 0 && testFlag[0] == '1')
		{
			WarnUnsupportedBuild("WNB_TEST_UNSUPPORTED is set");
			return 0;
		}

		if (witcher_native_bridge::CanMarshalStrings())
		{
			witcher_native_bridge::DebugLog("script string marshalling resolution OK");
			if (!witcher_native_bridge::imports::RegisterAll())
				witcher_native_bridge::DebugLog("failed to queue one or more built-in imports");
		}
		else
		{
			witcher_native_bridge::DebugLog("script string marshalling resolution unavailable; StringToName not queued");
			WarnUnsupportedBuild("script strings can't be passed");
			return 0;
		}

		if (!witcher_native_bridge::InstallRegistrationHook())
		{
			witcher_native_bridge::DebugLog("registration hook failed: " + witcher_native_bridge::RegistrationError());
			WarnUnsupportedBuild("its hook could not be installed (" + witcher_native_bridge::RegistrationError() + ")");
			return 0;
		}

		witcher_native_bridge::DebugLog("registration hook installed OK");
		return 0;
	}
} // namespace

BOOL APIENTRY DllMain(HMODULE module, DWORD reason, LPVOID)
{
	switch (reason)
	{
	case DLL_PROCESS_ATTACH: {
		DisableThreadLibraryCalls(module);
		HANDLE thread = CreateThread(nullptr, 0, InitThreadProc, nullptr, 0, nullptr);
		if (thread)
			CloseHandle(thread);
		break;
	}

	case DLL_PROCESS_DETACH:
		break;
	}

	return TRUE;
}
