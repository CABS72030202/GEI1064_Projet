% A2_RLA_reference.m - Independent MATLAB reference of A2 (relaxed look-ahead LMS)
%   y(n) = w(n-D2)' x(n),  e(n) = d(n) - y(n)
%   w(n) = w(n-D2) + mu * sum_{i=0}^{LA-1} e(n-D1-i) x(n-D1-i)
%   D1 = 5, D2 = 3, LA = 3. All delayed states start at zero.
clear; close all; clc;
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'common'));
P = project_params();
load(fullfile(P.data_dir,'dataset.mat'), 'x', 'd');

y = zeros(P.Ns,1); e = zeros(P.Ns,1); W = zeros(P.Ns,P.N);
xv   = zeros(P.N,1);                      % x(n) ... x(n-4)
wbuf = zeros(P.N,P.D2);                   % [w(n-1) ... w(n-D2)]
ubuf = zeros(P.N,P.D1+P.LA-1);            % [u(n-1) ... u(n-D1-LA+1)], u = mu e x
for n = 1:P.Ns
    xv   = [x(n); xv(1:end-1)];
    wd2  = wbuf(:,P.D2);                                      % w(n-D2)
    y(n) = qfix(wd2.'*xv, P.W, P.F, 'trunc', 'sat');         % FIR
    e(n) = qfix(d(n) - y(n), P.W, P.F, 'trunc', 'sat');      % error
    u    = qfix(P.mu*e(n)*xv, P.W, P.F, 'trunc', 'sat');     % mu e(n) x(n)
    uall = [u ubuf];                                          % u(n) ... u(n-D1-LA+1)
    s    = sum(uall(:, P.D1+1 : P.D1+P.LA), 2);              % sum relaxation (exact)
    w    = qfix(wd2 + s, P.W, P.F, 'trunc', 'sat');          % weight update
    wbuf = [w wbuf(:,1:end-1)];
    ubuf = uall(:,1:end-1);
    W(n,:) = w.';
end

ref.x = x; ref.d = d; ref.y = y; ref.e = e; ref.w = W;
ref.conv = conv_metrics(e, P);
save(fullfile(P.data_dir,'A2_ref.mat'), 'ref');
fprintf('A2: MSE_start=%.5f  MSE_ss=%.6f  Ge=%.2f dB\n', ref.conv.MSE_start, ref.conv.MSE_ss, ref.conv.Ge);
fprintf('A2 final weights: [%s]\n', sprintf(' %.5f', W(end,:)));

% Distance between A1 and A2 final weights
A1 = load(fullfile(P.data_dir,'A1_ref.mat'));
fprintf('Delta_w(A1,A2) = %.5f\n', norm(A1.ref.w(end,:) - W(end,:)));

mc_file = fullfile(P.data_dir,'A2_mc.mat');
if exist(mc_file,'file')
    export_results('A2', 'A2_RLA_D1_5_D2_3', ref, load(mc_file), P);
end
