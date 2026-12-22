#ifndef RUNNER_SINGLE_INSTANCE_H_
#define RUNNER_SINGLE_INSTANCE_H_

#include <windows.h>

// Pesan yang meminta instance yang sudah berjalan menampilkan jendelanya.
UINT ShowWindowMessage();

// False bila sudah ada instance lain; jendelanya diminta tampil.
bool ClaimSingleInstance();

#endif  // RUNNER_SINGLE_INSTANCE_H_
