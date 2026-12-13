// File: fir_lms.cpp
// Author: Sebastien Cabana
// Date: 2026-10-07
// Description: This file contains the implementation of the FIR-LMS filter.

#include "fir_lms.h"

data_t fir_lms(data_t yn, data_t mu, data_t inp) {
	// Keep the filter state across calls so the FIR history and learned coefficients persist.
	static data_t samples[FIR_TAPS] = {0.0};
	static data_t weights[FIR_TAPS] = {0.0};
	static unsigned int sample_count = 0;
	data_t error = 0;
	data_t inpest = 0;
	unsigned int i;

	// Shift the sample window so the newest value sits at the front, matching the MATLAB model.
	for (i = FIR_TAPS - 1; i > 0; --i) {
		samples[i] = samples[i - 1];
	}
	samples[0] = yn;

	// Compute the current filter output before the adaptive update, using the latest weights.
	for (i = 0; i < FIR_TAPS; ++i) {
		inpest += weights[i] * samples[i];
	}

	// Update the coefficients only while the training phase is active; after that, the filter freezes.
	if (sample_count < N_TRAIN) {
		error = inp - inpest;
		for (i = 0; i < FIR_TAPS; ++i) {
			weights[i] += mu * error * samples[i];
		}
	}

	// Count every processed sample, even after training ends, so the state remains in sync.
	++sample_count;
	return inpest;
}
