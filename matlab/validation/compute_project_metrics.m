% compute_project_metrics.m - Recomputes validation, convergence and timing gains
%   from the CSV files of 01_CSV (no simulation needed).
%   Windows: MSE_start on n = 1..200, MSE_ss on n = 1801..2000.
clear; clc;
csvd = fullfile(fileparts(mfilename('fullpath')), '..', '01_CSV');      % evidence ZIP layout
if ~exist(csvd, 'dir')
    csvd = fullfile(fileparts(mfilename('fullpath')), '..', '..', 'data', 'csv');   % repository layout
end
ws = 1:200; wss = 1801:2000;

files = {'A0','A0_FIR'; 'A1','A1_LMS'; 'A2','A2_RLA_D1_5_D2_3'; 'A3','A3_RLA_Retimed'};
fprintf('%-4s %10s %10s %10s %10s %10s %10s %10s %8s\n', 'arch', 'Emax_y', 'MSE_y', ...
    'Emax_e', 'MSE_e', 'Ew_max', 'MSE_start', 'MSE_ss', 'Ge_dB');
for k = 1:size(files,1)
    S = read_project_csv(fullfile(csvd, [files{k,2} '_signals.csv']));
    dy = S.y_matlab - S.y_mc;
    r = struct('Emax_y', max(abs(dy)), 'MSE_y', mean(dy.^2), 'Emax_e', NaN, 'MSE_e', NaN, ...
               'Ew', NaN, 'MS', NaN, 'MSS', NaN, 'Ge', NaN);
    if isfield(S, 'e_matlab')
        de = S.e_matlab - S.e_mc;
        r.Emax_e = max(abs(de)); r.MSE_e = mean(de.^2);
        r.MS = mean(S.e_mc(ws).^2); r.MSS = mean(S.e_mc(wss).^2);
        r.Ge = 10*log10(r.MS / r.MSS);
        Wt = read_project_csv(fullfile(csvd, [files{k,2} '_weights.csv']));
        dw = 0;
        for t = 0:4
            dw = max(dw, max(abs(Wt.(sprintf('w%d_matlab',t)) - Wt.(sprintf('w%d_mc',t)))));
        end
        r.Ew = dw;
    end
    fprintf('%-4s %10.3g %10.3g %10.3g %10.3g %10.3g %10.4g %10.4g %8.2f\n', files{k,1}, ...
        r.Emax_y, r.MSE_y, r.Emax_e, r.MSE_e, r.Ew, r.MS, r.MSS, r.Ge);
end

% A2 vs A3 equivalence (A3 CSV holds the A2 outputs aligned on A3)
S = read_project_csv(fullfile(csvd, 'A3_RLA_Retimed_signals.csv'));
fprintf('\nA2-A3: Emax_y = %g, MSE_y = %g, Emax_e = %g\n', max(S.abs_dy_A2_A3), ...
    mean(S.abs_dy_A2_A3.^2), max(S.abs_de_A2_A3));

% A0 coefficients: rebuild y from x
C = read_project_csv(fullfile(csvd, 'A0_FIR_coefficients.csv'));
S = read_project_csv(fullfile(csvd, 'A0_FIR_signals.csv'));
yr = floor(filter(C.coefficient, 1, S.x) * 2^14) / 2^14;     % Fix16_14 truncation
fprintf('A0 rebuilt from coefficients: Emax_y = %g\n', max(abs(yr - S.y_matlab)));

% Critical-path gains
T = read_project_csv(fullfile(csvd, 'timing_comparison.csv'));
cp = T.critical_path_ns;                     % rows A0, A1, A2, A3
G = @(a, b) 100*(a - b)/a;
fprintf('\nG_CP RLA = %.1f %%, G_CP RET = %.1f %%, G_CP TOTAL = %.1f %%\n', ...
    G(cp(2), cp(3)), G(cp(3), cp(4)), G(cp(2), cp(4)));
f = T.estimated_fmax_mhz;                    % Fmax = 1000/(T_target - WNS)
fprintf('G_f RLA = %.1f %%, G_f RET = %.1f %%, G_f TOTAL = %.1f %%\n', ...
    100*(f(3)/f(2) - 1), 100*(f(4)/f(3) - 1), 100*(f(4)/f(2) - 1));

