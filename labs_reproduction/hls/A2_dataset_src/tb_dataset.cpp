// tb_dataset.cpp - Run the Lab A2 FIR-LMS on the project dataset and compare with A1_ref.mat
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include "fir_lms.h"

int main(void) {
	FILE *fx = fopen("x.txt", "r"), *fd = fopen("d.txt", "r");
	FILE *fy = fopen("y_ref.txt", "r"), *fe = fopen("e_ref.txt", "r");
	FILE *fo = fopen("hls_dataset_results.txt", "w");
	if (!fx || !fd || !fy || !fe || !fo) { fprintf(stderr, "missing data files\n"); return EXIT_FAILURE; }
	double x, d, yr, er, emax_y = 0, emax_e = 0;
	data_t mu = MU;
	int n = 0;
	while (fscanf(fx, "%lf", &x) == 1 && fscanf(fd, "%lf", &d) == 1 &&
	       fscanf(fy, "%lf", &yr) == 1 && fscanf(fe, "%lf", &er) == 1) {
		data_t din = d;
		data_t y = fir_lms((data_t)x, mu, din);
		data_t e = din - y;                       // error as computed inside fir_lms
		double ey = fabs((double)y - yr), ee = fabs((double)e - er);
		if (ey > emax_y) emax_y = ey;
		if (ee > emax_e) emax_e = ee;
		fprintf(fo, "%d %.12g %.12g %.12g %.12g\n", n, (double)y, yr, (double)e, er);
		++n;
	}
	fclose(fx); fclose(fd); fclose(fy); fclose(fe); fclose(fo);
	printf("DATASET samples=%d Emax_y=%.6g Emax_e=%.6g (LSB=%.6g)\n", n, emax_y, emax_e, 1.0 / 16384);
	return n == N_SAMPLES ? EXIT_SUCCESS : EXIT_FAILURE;
}
