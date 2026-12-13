% ch11_precision.m - Numerical study of precision configurations P0, P1, P2
%   Writes chapter11_precision.csv and chapter11_signal_formats.csv
clear; close all; clc;
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'common'));
P  = project_params();
load(fullfile(P.data_dir,'dataset.mat'), 'x', 'd');
load(fullfile(P.data_dir,'A3_HIGH_PRECISION.mat'), 'HP');
TD = readtable(fullfile(P.csv_dir,'chapter11_wordlength_decision.csv'));

% Configurations: name, word length, rounding, overflow, integer bits removed
% (the *_UNDERSIZED cases remove one integer bit on purpose to study overflow)
cfgs = {'BASE_UNIFORM_16',16,'trunc','sat',0;
        'P0',16,'trunc','sat',0;
        'P1_TRUNC',14,'trunc','sat',0;  'P1_ROUND',14,'round','sat',0;
        'P2',12,'trunc','sat',0;        'P2_ROUND',12,'round','sat',0;
        'P1_UNDERSIZED_SAT',14,'trunc','sat',1;
        'P1_UNDERSIZED_WRAP',14,'trunc','wrap',1};
groups = {'in','y','e','u','w'};
res = {}; fmt = {};
for c = 1:size(cfgs,1)
    cfg.rnd = cfgs{c,3}; cfg.ovf = cfgs{c,4}; Wl = cfgs{c,2};
    for g = 1:numel(groups)
        if strcmp(cfgs{c,1},'BASE_UNIFORM_16')
            I = 2;                                 % uniform Fix16_14 (A3 baseline)
        else
            I = TD.integer_bits(and(strcmp(TD.signal_group,groups{g}), TD.total_bits==Wl));
            I = max(I - cfgs{c,5}, 0);
        end
        cfg.fmt.(groups{g}) = [Wl Wl-I];
        fmt(end+1,:) = {cfgs{c,1}, groups{g}, Wl, Wl-I, 'true', cfg.rnd, cfg.ovf};
    end
    R  = rla_fx(x, d, P, cfg);
    qy = HP.y - R.y;
    C  = conv_metrics(R.e, P);
    nov = sum(cell2mat(struct2cell(R.nov)));
    res(end+1,:) = {cfgs{c,1}, Wl, cfg.rnd, cfg.ovf, mean(qy.^2), ...
        10*log10(sum(HP.y.^2)/sum(qy.^2)), mean((HP.e - R.e).^2), ...
        norm(HP.w(end,:) - R.w(end,:)), max(abs(HP.w(:) - R.w(:))), ...
        C.MSE_start, C.MSE_ss, C.Ge, nov};
end
T = cell2table(res, 'VariableNames', {'configuration','word_length','rounding','overflow_mode', ...
    'MSE_y','SNRq_dB','MSE_e','final_weight_error','Ew_max','MSE_start','MSE_ss','Ge_dB','N_overflow'});
writetable(T, fullfile(P.csv_dir,'chapter11_precision.csv'));
writetable(cell2table(fmt, 'VariableNames', {'configuration','signal_group','word_length', ...
    'fractional_bits','signed','rounding_mode','overflow_mode'}), ...
    fullfile(P.csv_dir,'chapter11_signal_formats.csv'));
disp(T);
