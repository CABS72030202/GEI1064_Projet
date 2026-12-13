% gen_dataset.m - Official data set of the project (adapted from Lab A1 FIR_LMS_EQ.m)
%   x(n) : channel output + AWGN (filter input), Fix16_14
%   d(n) : transmitted symbols (desired signal), Fix16_14
%   w_A0 : fixed A0 coefficients = final weights of a floating-point LMS, Fix16_14
clear; close all; clc;
P = project_params();
rng(P.seed);

s  = 0.5*sign(2*randn(P.Ns,1) + 1);          % binary symbols (Lab A1)
yc = filter(P.h, 1, s);                       % channel output
nz = randn(P.Ns,1) * sqrt(var(yc) / 10^(P.SNR/10));
x  = qfix(yc + nz, P.W, P.F, 'round', 'sat');
d  = qfix(s,       P.W, P.F, 'round', 'sat');

% Floating-point LMS to obtain the fixed A0 coefficients
w = zeros(P.N,1); xv = zeros(P.N,1);
for n = 1:P.Ns
    xv = [x(n); xv(1:end-1)];
    e  = d(n) - w.'*xv;
    w  = w + P.mu*e*xv;
end
w_A0 = qfix(w, P.W, P.F, 'round', 'sat');

if ~exist(P.data_dir,'dir'), mkdir(P.data_dir); end
if ~exist(P.csv_dir,'dir'),  mkdir(P.csv_dir);  end
save(fullfile(P.data_dir,'dataset.mat'), 'x', 'd', 'w_A0', 'P');

% Inputs for Model Composer (From Workspace: [time value])
t = (0:P.Ns-1).';
x_in = [t x]; d_in = [t d];
save(fullfile(P.data_dir,'mc_inputs.mat'), 'x_in', 'd_in', 'w_A0');

fprintf('Dataset: Ns=%d, x in [%.4f, %.4f], SNR=%d dB\n', P.Ns, min(x), max(x), P.SNR);
fprintf('w_A0 = [%s]\n', sprintf(' %.6f', w_A0));
