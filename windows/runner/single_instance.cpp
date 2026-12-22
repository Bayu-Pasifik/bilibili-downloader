#include "single_instance.h"

UINT ShowWindowMessage() {
  static const UINT message =
      ::RegisterWindowMessageW(L"BilibiliDownloaderShow");
  return message;
}

bool ClaimSingleInstance() {
  // Sengaja tidak ditutup: dipegang selama proses hidup.
  ::CreateMutexW(nullptr, FALSE, L"Local\\BilibiliDownloader.SingleInstance");
  if (::GetLastError() != ERROR_ALREADY_EXISTS) return true;

  const HWND window = ::FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW",
                                    L"Bilibili Downloader");
  if (window) {
    DWORD process = 0;
    ::GetWindowThreadProcessId(window, &process);
    ::AllowSetForegroundWindow(process);
    ::PostMessageW(window, ShowWindowMessage(), 0, 0);
  }
  return false;
}
