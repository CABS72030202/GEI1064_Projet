// File: fir_lms_test.cpp
// Author: Sebastien Cabana
// Date: 2026-10-07
// Description: Compare the FIR-LMS implementation against MATLAB's reference output.

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include "fir_lms.h"

int main(void) {
	// Open the received signal, training input, and MATLAB reference files.
	FILE *yn_file = fopen("yn.txt", "r");
	FILE *inp_file = fopen("inp.txt", "r");
	FILE *reference_file = fopen("inpest.txt", "r");
	FILE *results_file;

	// Keep track of the sample count and the error metrics used in the final pass/fail summary.
	size_t sample_count = 0;
	double squared_error_sum = 0.0;
	double max_error = 0.0;
	double yn_double;
	double inp_double;
	data_t yn;						// Converted input value
	data_t mu = MU;					// Step size used by the MATLAB reference
	data_t inp = 0;					// Training reference, converted to fixed point
	data_t inpest;					// Output estimate from the FIR-LMS filter
	double expected;
	double actual;
	double absolute_error;
	double unused_input;
	int yn_status;
	int reference_status;
	double rmse;
	size_t failed_samples = 0;

	// Stop early if the required data files are missing.
	if (yn_file == NULL || inp_file == NULL || reference_file == NULL) {
		fprintf(stderr, "Could not open yn.txt, inp.txt, or inpest.txt. Run the MATLAB script first.\n");
		return EXIT_FAILURE;
	}

	// Save each comparison row so the result can be inspected sample by sample.
	results_file = fopen("fir_lms_results.txt", "w");
	if (results_file == NULL) {
		fprintf(stderr, "Could not create fir_lms_results.txt.\n");
		return EXIT_FAILURE;
	}

	// Read the MATLAB output and the received signal together to catch any file-length mismatch.
	while (1) {
		yn_status = fscanf(yn_file, "%lf", &yn_double);
		reference_status = fscanf(reference_file, "%lf", &expected);

		// Stop only when both files finish at the same time.
		if (yn_status == EOF && reference_status == EOF) {
			break;
		}

		// If either stream ends early, the files are not aligned and the test should stop.
		if (yn_status != 1 || reference_status != 1) {
			fprintf(stderr, "yn.txt and inpest.txt must contain the same number of valid values.\n");
			return EXIT_FAILURE;
		}

		// Convert the MATLAB text values to fixed point at the function boundary.
		yn = yn_double;
		inp = 0;
		if (sample_count < N_TRAIN) {
			if (fscanf(inp_file, "%lf", &inp_double) != 1) {
				fprintf(stderr, "inp.txt ended before all training samples were read.\n");
				return EXIT_FAILURE;
			}
			inp = inp_double;
		}

		// Run one sample through the FIR-LMS filter and compare it to the MATLAB reference.
		inpest = fir_lms(yn, mu, inp);
		actual = (double)inpest;
		absolute_error = fabs(actual - expected);

		// Track the total error and the largest single error for the summary report.
		squared_error_sum += absolute_error * absolute_error;
		if (absolute_error > max_error) {
			max_error = absolute_error;
		}

		// Save the sample result for later inspection: index, C output, MATLAB output, absolute error.
		fprintf(results_file, "%zu %.12g %.12g %.12g\n", sample_count, actual, expected, absolute_error);
		if (absolute_error > MAX_ABS_ERROR) {
			++failed_samples;
		}

		// Advance one sample in all three input streams before the next loop iteration.
		++sample_count;
	}

	// Check the expected MATLAB signal lengths and ensure the training file has no extra values.
	if (sample_count != N_SAMPLES || fscanf(inp_file, "%lf", &unused_input) != EOF) {
		fprintf(stderr, "Expected %d samples and exactly %d values in inp.txt.\n", N_SAMPLES, N_TRAIN);
		return EXIT_FAILURE;
	}

	// Close all files before printing the final validation summary.
	fclose(yn_file);
	fclose(inp_file);
	fclose(reference_file);
	fclose(results_file);

	// RMSE summarizes the quantization error; acceptance is based on every sample.
	rmse = sqrt(squared_error_sum / (double)sample_count);
	printf("Compared %zu samples against MATLAB inpest.\n", sample_count);
	printf("Maximum absolute error: %.12g (limit %.12g)\n", max_error, MAX_ABS_ERROR);
	printf("RMSE: %.12g\n", rmse);
	printf("Samples exceeding the per-sample limit: %zu\n", failed_samples);
	printf("Per-sample results: fir_lms_results.txt\n");

	if (failed_samples != 0) {
		printf("FAIL: FIR-LMS output differs from MATLAB beyond tolerance.\n");
		return EXIT_FAILURE;
	}

	printf("PASS: FIR-LMS output matches MATLAB within tolerance.\n");
	return EXIT_SUCCESS;
}
