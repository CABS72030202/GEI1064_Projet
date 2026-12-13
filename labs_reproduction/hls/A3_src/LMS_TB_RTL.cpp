// Self-contained test bench for the RTL trace (lab A3, part 5).
// All values are hard coded: no file is read.
#include <cstdio>
#include <cmath>
#include "LMS.h"

#define LEN      10   // length of the hard-coded vectors
#define NB_TRAIN 40   // number of training samples
#define NB_TOTAL 50   // total number of samples (training + equalization)
#define EPSILON  0.01f

// Input vector: binary signal (+/-0.5), as in the MATLAB model.
const float x_vec[LEN] = { 0.5f, -0.5f,  0.5f,  0.5f, -0.5f,
                          -0.5f,  0.5f, -0.5f, -0.5f,  0.5f };

// Reference vector: linear combination of the inputs,
// d[n] = 0.5*x[n] + 0.25*x[n-1]
const float d_vec[LEN] = { 0.375f, -0.125f,  0.125f,  0.375f, -0.125f,
                          -0.375f,  0.125f, -0.125f, -0.375f,  0.125f };

// Adaptation step
const float MU = 1.0f;

int main(void)
{
	int nbErr = 0;

	for (int n = 0; n < NB_TOTAL; n++)
	{
		in_t  x   = x_vec[n % LEN];
		in_t  ref = d_vec[n % LEN];
		out_t y;

		fir_LMS(&x, &y, MU, ref, NB_TRAIN);

		float e = (float)ref - (float)y;
		printf("n=%2d  x=% .3f  d=% .4f  y=% .5f  e=% .5f\n",
		       n, (float)x, (float)ref, (float)y, e);

		// After training, the filter must reproduce the reference
		if (n >= NB_TRAIN && fabsf(e) > EPSILON)
			nbErr++;
	}

	if (nbErr == 0)
		printf("PASS: output matches the reference after training\n");
	else
		printf("FAIL: %d samples exceed the tolerance\n", nbErr);

	return nbErr;
}
