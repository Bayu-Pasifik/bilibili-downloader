#include "disk_space.h"

#include <windows.h>

int64_t FreeSpace(const std::string& path) {
  const int length =
      ::MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, nullptr, 0);
  if (length <= 0) return -1;
  std::wstring wide(length, L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, wide.data(), length);
  ULARGE_INTEGER free;
  if (!::GetDiskFreeSpaceExW(wide.c_str(), &free, nullptr, nullptr)) return -1;
  return static_cast<int64_t>(free.QuadPart);
}
