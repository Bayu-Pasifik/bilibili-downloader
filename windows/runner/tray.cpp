#include "tray.h"

#include <cwchar>

#include "resource.h"
#include "single_instance.h"

namespace {

constexpr UINT kTrayMessage = WM_APP + 1;
constexpr UINT kOpen = 1;
constexpr UINT kExit = 2;

}  // namespace

void Tray::set_enabled(HWND window, bool enabled) {
  enabled_ = enabled;
  if (!enabled && shown_) Restore(window);
}

void Tray::Show(HWND window) {
  icon_ = {};
  icon_.cbSize = sizeof(icon_);
  icon_.hWnd = window;
  icon_.uID = 1;
  icon_.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP;
  icon_.uCallbackMessage = kTrayMessage;
  icon_.hIcon =
      ::LoadIcon(::GetModuleHandle(nullptr), MAKEINTRESOURCE(IDI_APP_ICON));
  wcscpy_s(icon_.szTip, L"Bilibili Downloader");
  // Jendela hanya disembunyikan bila ikonnya benar-benar ada.
  shown_ = ::Shell_NotifyIconW(NIM_ADD, &icon_) != FALSE;
  if (shown_) ::ShowWindow(window, SW_HIDE);
}

void Tray::Remove() {
  if (shown_) ::Shell_NotifyIconW(NIM_DELETE, &icon_);
  shown_ = false;
}

void Tray::Restore(HWND window) {
  Remove();
  ::ShowWindow(window, SW_SHOW);
  // SW_RESTORE pada jendela yang tidak diminimalkan membatalkan maximize.
  if (::IsIconic(window)) ::ShowWindow(window, SW_RESTORE);
  ::SetForegroundWindow(window);
}

void Tray::Menu(HWND window) {
  HMENU menu = ::CreatePopupMenu();
  ::AppendMenuW(menu, MF_STRING, kOpen, L"Buka");
  ::AppendMenuW(menu, MF_STRING, kExit, L"Keluar");
  POINT point;
  ::GetCursorPos(&point);
  // Tanpa ini menu tidak menutup saat diklik di luar.
  ::SetForegroundWindow(window);
  const UINT choice = ::TrackPopupMenu(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON,
                                       point.x, point.y, 0, window, nullptr);
  ::DestroyMenu(menu);
  if (choice == kOpen) Restore(window);
  if (choice == kExit) {
    Restore(window);
    // Lewat jalur tutup biasa agar antrean disimpan dan proses dihentikan.
    ::PostMessage(window, WM_CLOSE, 0, 0);
  }
}

std::optional<LRESULT> Tray::HandleMessage(HWND window, UINT message,
                                           WPARAM wparam, LPARAM lparam) {
  // Explorer yang dimulai ulang kehilangan semua ikon.
  static const UINT taskbar_created =
      ::RegisterWindowMessageW(L"TaskbarCreated");
  if (message == taskbar_created && shown_) {
    ::Shell_NotifyIconW(NIM_ADD, &icon_);
    return std::nullopt;
  }
  if (message == ShowWindowMessage()) {
    Restore(window);
    return 0;
  }
  if (message == WM_SIZE && wparam == SIZE_MINIMIZED && enabled_) {
    Show(window);
    return std::nullopt;
  }
  if (message == kTrayMessage) {
    if (lparam == WM_LBUTTONUP) Restore(window);
    if (lparam == WM_RBUTTONUP) Menu(window);
    return 0;
  }
  return std::nullopt;
}
