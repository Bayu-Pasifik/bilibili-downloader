#ifndef RUNNER_TRAY_H_
#define RUNNER_TRAY_H_

#include <windows.h>

#include <shellapi.h>

#include <optional>

// Saat diaktifkan, jendela yang diminimalkan disembunyikan ke area notifikasi.
class Tray {
 public:
  void set_enabled(HWND window, bool enabled);

  // Mengembalikan nilai bila pesan sudah ditangani.
  std::optional<LRESULT> HandleMessage(HWND window, UINT message, WPARAM wparam,
                                       LPARAM lparam);

  void Remove();

 private:
  void Show(HWND window);
  void Restore(HWND window);
  void Menu(HWND window);

  bool enabled_ = false;
  bool shown_ = false;
  NOTIFYICONDATAW icon_ = {};
};

#endif  // RUNNER_TRAY_H_
