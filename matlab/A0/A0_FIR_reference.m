% A0_FIR_reference.m - Independent MATLAB reference of A0 (fixed 5-tap FIR)
%   y(n) = sum_k w_k x(n-k), x(n) = 0 for n < 0
%   Products and sum in full precision, output converted to Fix16_14 (trunc, sat)
clear; close all; clc;
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'common'));
P = project_params();
load(fullfile(P.data_dir,'dataset.mat'), 'x', 'd', 'w_A0');

y  = zeros(P.Ns,1);
xv = zeros(P.N,1);                        % x(n) ... x(n-4)
for n = 1:P.Ns
    xv   = [x(n); xv(1:end-1)];
    y(n) = qfix(w_A0.'*xv, P.W, P.F, 'trunc', 'sat');
end

ref.x = x; ref.d = d; ref.y = y; ref.e = []; ref.w = [];
save(fullfile(P.data_dir,'A0_ref.mat'), 'ref');
fprintf('A0 reference done: max|y| = %.4f\n', max(abs(y)));

% Comparison with Model Composer if results are available
mc_file = fullfile(P.data_dir,'A0_mc.mat');
if exist(mc_file,'file')
    export_results('A0', 'A0_FIR', ref, load(mc_file), P);
end
