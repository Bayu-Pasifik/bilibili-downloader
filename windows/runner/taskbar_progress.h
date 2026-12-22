#ifndef RUNNER_TASKBAR_PROGRESS_H_
#define RUNNER_TASKBAR_PROGRESS_H_

#include <windows.h>

// Progress 0..1 pada ikon taskbar; nilai negatif menghilangkannya.
bool SetTaskbarProgress(HWND window, double fraction);

#endif  // RUNNER_TASKBAR_PROGRESS_H_
