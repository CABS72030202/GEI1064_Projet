% ch11_validate_mc.m - Bit-exact validation of the A3 precision variants (Model Composer)
%   For each configuration: cfg from chapter11_signal_formats.csv, rla_fx reference,
%   alignment with L = 4 (A3 latency), Emax on y, e and w. Writes chapter11_mc_validation.csv
clear; close all; clc;
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'common'));
P  = project_params();
load(fullfile(P.data_dir,'dataset.mat'), 'x', 'd');
T  = readtable(fullfile(P.csv_dir,'chapter11_signal_formats.csv'), 'TextType', 'char');
names = {'P0','P1_TRUNC','P1_ROUND','P2'};
L = 4; Ns = P.Ns; res = {};
for i = 1:numel(names)
    f = fullfile(P.data_dir, ['A3_' names{i} '_mc.mat']);
    if ~exist(f, 'file'), fprintf('%s: no Model Composer results\n', names{i}); continue; end
    r = T(strcmp(T.configuration, names{i}), :);
    cfg = struct('rnd', r.rounding_mode{1}, 'ovf', r.overflow_mode{1});
    for k = 1:height(r), cfg.fmt.(r.signal_group{k}) = [r.word_length(k) r.fractional_bits(k)]; end
    R  = rla_fx(x, d, P, cfg);
    mc = load(f);
    Ey = max(abs(R.y - mc.y_mc(1+L:L+Ns)));
    Ee = max(abs(R.e - mc.e_mc(1+L:L+Ns)));
    Ew = max(max(abs(R.w - mc.w_mc(1+L:L+Ns,:))));
    fprintf('%-9s L = %d  Emax_y = %.3g  Emax_e = %.3g  Ew_max = %.3g\n', names{i}, L, Ey, Ee, Ew);
    res(end+1,:) = {names{i}, L, Ey, Ee, Ew}; %#ok<SAGROW>
end
writetable(cell2table(res, 'VariableNames', {'configuration','latency','Emax_y','Emax_e','Ew_max'}), ...
    fullfile(P.csv_dir,'chapter11_mc_validation.csv'));
