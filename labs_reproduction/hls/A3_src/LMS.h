#ifndef LMS_H_
#define LMS_H_

#define N	5

#include <ap_fixed.h>

//#define INTEGER
#define FLOATING

#define W_IN    10
#define IW_IN   1
#define W_OUT   11
#define IW_OUT  1
#define W_COEF  14
#define IW_COEF 2

#ifdef INTEGER
typedef int in_t;
typedef int out_t;
typedef int coef_t;
#elif defined FLOATING
typedef float in_t;
typedef float out_t;
typedef float coef_t;
#else
typedef ap_fixed<W_IN,IW_IN> in_t;
typedef ap_fixed<W_OUT,IW_OUT> out_t;
typedef ap_fixed<W_COEF,IW_COEF> coef_t;
#endif

void fir (
		out_t *y,
		coef_t c[N],
		in_t *x,
		in_t input[N]);

void LMS(out_t y,
		in_t ref_in,
		in_t mhu,
		in_t shift_reg[N],
		coef_t updated_c[N]);

void fir_LMS(in_t *x,
		out_t *y,
		in_t mhu,
		in_t ref_in,
		int nbTrain);

#endif
