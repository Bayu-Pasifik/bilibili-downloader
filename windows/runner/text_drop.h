#ifndef RUNNER_TEXT_DROP_H_
#define RUNNER_TEXT_DROP_H_

#include <windows.h>

#include <functional>
#include <string>

// Menerima teks (termasuk link dari browser) yang diseret ke |window|.
// |on_text| menerima UTF-8. Kembalikan false bila gagal didaftarkan.
bool RegisterTextDrop(HWND window,
                      std::function<void(const std::string&)> on_text);

void RevokeTextDrop(HWND window);

#endif  // RUNNER_TEXT_DROP_H_
