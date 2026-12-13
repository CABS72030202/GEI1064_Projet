// File: fir_lms.h
// Author: Sebastien Cabana
// Date: 2026-10-07
// Description: Shared constants and function prototype for the FIR-LMS equalizer.

#ifndef FIR_LMS_H_
#define FIR_LMS_H_

#include <ap_fixed.h>

typedef ap_fixed<16, 2> data_t;

// Parameters used by FIR_LMS_EQ_2.m.
#define FIR_TAPS            5
#define N_TRAIN             2000  // reproduction: train on all samples like A1_ref.mat
#define N_SAMPLES           2000
#define MU                  0.25
#define MAX_ABS_ERROR       0.01

// Process one received sample and return the output estimate before the LMS update.
data_t fir_lms(data_t yn, data_t mu, data_t inp);

#endif
