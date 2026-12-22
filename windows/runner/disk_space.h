#ifndef RUNNER_DISK_SPACE_H_
#define RUNNER_DISK_SPACE_H_

#include <cstdint>
#include <string>

// Byte yang masih bisa dipakai di folder |path| (UTF-8), atau -1.
int64_t FreeSpace(const std::string& path);

#endif  // RUNNER_DISK_SPACE_H_
