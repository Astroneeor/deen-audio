#include "single_instance.h"

namespace {

// Window class of every Flutter runner window (see win32_window.cpp).
constexpr wchar_t kRunnerWindowClass[] = L"FLUTTER_RUNNER_WIN32_WINDOW";

// The main window of the copy that is already running, or nullptr. Finds
// hidden (tray) and minimised windows too.
HWND FindRunningWindow() {
  HWND candidate = nullptr;
  for (;;) {
    candidate =
        ::FindWindowExW(nullptr, candidate, kRunnerWindowClass, nullptr);
    if (candidate == nullptr) {
      return nullptr;
    }
    if (::GetPropW(candidate, kInstanceWindowProp) != nullptr) {
      return candidate;
    }
  }
}

}  // namespace

UINT ActivateMessage() {
  static const UINT message = ::RegisterWindowMessageW(L"DeenAudio.Activate");
  return message;
}

bool ClaimSingleInstance() {
  HANDLE mutex = ::CreateMutexW(nullptr, FALSE, kInstanceMutexName);
  const DWORD error = ::GetLastError();
  const bool already_running =
      (mutex != nullptr && error == ERROR_ALREADY_EXISTS) ||
      (mutex == nullptr && error == ERROR_ACCESS_DENIED);
  if (!already_running) {
    // Deliberately never closed: Windows releases both when the process
    // ends. The Global one only lets an installer started from another
    // session see that the app is running.
    ::CreateMutexW(nullptr, FALSE, kInstanceMutexGlobalName);
    return true;
  }
  if (mutex != nullptr) {
    ::CloseHandle(mutex);
  }

  // The first copy may still be creating its window: retry for ~3 s.
  for (int attempt = 0; attempt < 30; ++attempt) {
    HWND existing = FindRunningWindow();
    if (existing != nullptr) {
      DWORD process_id = 0;
      ::GetWindowThreadProcessId(existing, &process_id);
      // Without this, Windows only flashes the other copy's taskbar button.
      ::AllowSetForegroundWindow(process_id);
      ::PostMessageW(existing, ActivateMessage(), 0, 0);
      break;
    }
    ::Sleep(100);
  }
  return false;
}
