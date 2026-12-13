% A1_LMS_reference.m - Independent MATLAB reference of A1 (conventional FIR-LMS)
%   y(n) = w(n-1)' x(n),  e(n) = d(n) - y(n),  w(n) = w(n-1) + mu e(n) x(n)
%   Fixed point: Fix16_14 on y, e, mu*e*x and w (trunc, sat); full precision elsewhere
clear; close all; clc;
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'common'));
P = project_params();
load(fullfile(P.data_dir,'dataset.mat'), 'x', 'd');

y = zeros(P.Ns,1); e = zeros(P.Ns,1); W = zeros(P.Ns,P.N);
w  = zeros(P.N,1);                        % w(n-1), zero initial weights
xv = zeros(P.N,1);                        % x(n) ... x(n-4)
for n = 1:P.Ns
    xv   = [x(n); xv(1:end-1)];
    y(n) = qfix(w.'*xv, P.W, P.F, 'trunc', 'sat');           % FIR
    e(n) = qfix(d(n) - y(n), P.W, P.F, 'trunc', 'sat');      % error
    u    = qfix(P.mu*e(n)*xv, P.W, P.F, 'trunc', 'sat');     % mu e(n) x(n)
    w    = qfix(w + u, P.W, P.F, 'trunc', 'sat');            % weight update
    W(n,:) = w.';
end

ref.x = x; ref.d = d; ref.y = y; ref.e = e; ref.w = W;
ref.conv = conv_metrics(e, P);
save(fullfile(P.data_dir,'A1_ref.mat'), 'ref');
fprintf('A1: MSE_start=%.5f  MSE_ss=%.6f  Ge=%.2f dB\n', ref.conv.MSE_start, ref.conv.MSE_ss, ref.conv.Ge);
fprintf('A1 final weights: [%s]\n', sprintf(' %.5f', W(end,:)));

mc_file = fullfile(P.data_dir,'A1_mc.mat');
if exist(mc_file,'file')
    export_results('A1', 'A1_LMS', ref, load(mc_file), P);
end
