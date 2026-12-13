% A3_compare.m - Validation of A3 (A2 + cut-set retiming)
%   (1) MATLAB A2 reference vs A3 (Model Composer), latency aligned
%   (2) A2 (Model Composer) vs A3 (Model Composer), latency aligned
clear; close all; clc;
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'common'));
P  = project_params();
R  = load(fullfile(P.data_dir,'A2_ref.mat'));  ref = R.ref;
A2 = load(fullfile(P.data_dir,'A2_mc.mat'));
A3 = load(fullfile(P.data_dir,'A3_mc.mat'));

% (1) MATLAB vs A3: CSV columns, figures and metrics as for A0-A2
M = export_results('A3', 'A3_RLA_Retimed', ref, A3, P);

% (2) A2 vs A3: shift that aligns the two Model Composer runs
Ns = P.Ns; L2 = 2;                                   % latency of A2 (measured)
y2 = A2.y_mc(1+L2:L2+Ns); e2 = A2.e_mc(1+L2:L2+Ns); w2 = A2.w_mc(1+L2:L2+Ns,:);
y3 = A3.y_mc(1+M.L:M.L+Ns); e3 = A3.e_mc(1+M.L:M.L+Ns); w3 = A3.w_mc(1+M.L:M.L+Ns,:);
D.y = val_metrics(y2, y3); D.e = val_metrics(e2, e3); D.w = val_metrics(w2, w3);
D.shift = M.L - L2;
fprintf('A2 vs A3: shift = %d cycles\n', D.shift);
fprintf('A2 vs A3: MSE_y = %.3g  Emax_y = %.3g  Emax_e = %.3g  Ew_max = %.3g\n', ...
    D.y.MSE, D.y.Emax, D.e.Emax, D.w.Emax);
save(fullfile(P.data_dir,'A3_A2_metrics.mat'), 'D');

% Extra CSV columns required by section 6.5
fs = fullfile(P.csv_dir,'A3_RLA_Retimed_signals.csv');
T = readtable(fs); T.y_A2_mc = y2; T.abs_dy_A2_A3 = abs(y2 - y3);
T.e_A2_mc = e2; T.abs_de_A2_A3 = abs(e2 - e3);
writetable(T, fs);
fw = fullfile(P.csv_dir,'A3_RLA_Retimed_weights.csv');
TW = readtable(fw);
for k = 0:4, TW.(sprintf('w%d_A2_mc',k)) = w2(:,k+1); end
writetable(TW, fw);

f = figure('Position',[100 100 900 250]);
plot(1:Ns, abs(y2 - y3)); grid on; xlabel('n'); ylabel('|y_{A2}(n) - y_{A3}(n+L)|');
title('A3 - écart direct A2/A3 après alignement');
exportgraphics(f, fullfile(P.fig_dir,'A3_abs_dy_A2_A3.png'), 'Resolution', 200);
