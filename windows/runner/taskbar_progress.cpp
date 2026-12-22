#include "taskbar_progress.h"

#include <shobjidl.h>

bool SetTaskbarProgress(HWND window, double fraction) {
  ITaskbarList3* taskbar = nullptr;
  if (FAILED(::CoCreateInstance(CLSID_TaskbarList, nullptr,
                                CLSCTX_INPROC_SERVER,
                                IID_PPV_ARGS(&taskbar)))) {
    return false;
  }
  HRESULT done = taskbar->HrInit();
  if (SUCCEEDED(done)) {
    if (fraction < 0) {
      done = taskbar->SetProgressState(window, TBPF_NOPROGRESS);
    } else {
      done = taskbar->SetProgressValue(
          window, static_cast<ULONGLONG>(fraction * 1000), 1000);
    }
  }
  taskbar->Release();
  return SUCCEEDED(done);
}
