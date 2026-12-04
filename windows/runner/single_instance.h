#ifndef RUNNER_SINGLE_INSTANCE_H_
#define RUNNER_SINGLE_INSTANCE_H_

#include <windows.h>

// Only one copy of Deen Audio runs per user session. Closing the window
// normally hides it to the tray, so starting the app again must bring that
// copy back instead of starting a second one (two tray icons, two athans,
// two writers on the same database).

// Held for the life of the process. packaging/windows/deen_audio.iss lists
// the same names under AppMutex, so setup and uninstall can tell that the
// app is running. Keep the three places in step.
constexpr wchar_t kInstanceMutexName[] = L"DeenAudio.SingleInstance";
constexpr wchar_t kInstanceMutexGlobalName[] =
    L"Global\\DeenAudio.SingleInstance";

// Window property that marks the main window of the running copy. Every
// Flutter app uses the same window class, so the class alone is not enough.
constexpr wchar_t kInstanceWindowProp[] = L"DeenAudio.MainWindow";

// Registered window message a second launch posts to the running copy's
// main window: "show yourself and come to the front".
UINT ActivateMessage();

// Returns true if this is the only copy and startup should go on. Returns
// false after asking the copy that is already running to show its window;
// the caller should then exit. Debug and profile builds, and any build
// started with DEEN_AUDIO_ALLOW_SECOND_INSTANCE=1, always get true.
bool ClaimSingleInstance();

#endif  // RUNNER_SINGLE_INSTANCE_H_
