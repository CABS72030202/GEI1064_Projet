% ch11_statistics.m - High-precision reference (A3_HIGH_PRECISION) and node statistics
%   Writes chapter11_statistics.csv, chapter11_covariance.csv,
%   chapter11_signal_ranges.csv and chapter11_wordlength_decision.csv
clear; close all; clc;
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'common'));
P = project_params();
load(fullfile(P.data_dir,'dataset.mat'), 'x', 'd');

HP = rla_fx(x, d, P, []);                   % double-precision reference
save(fullfile(P.data_dir,'A3_HIGH_PRECISION.mat'), 'HP');
z = HP.z; names = HP.names(:);

% Statistics of each node
mu_z = mean(z).'; K = cov(z); va = diag(K); sd = sqrt(va);
mn = min(z).'; mx = max(z).'; ma = max(abs(z)).';
writetable(table(names, mu_z, va, sd, mn, mx, ma, 'VariableNames', ...
    {'signal','mean','variance','std','min','max','max_abs'}), ...
    fullfile(P.csv_dir,'chapter11_statistics.csv'));

% Covariance and correlation (long format)
C = K ./ max(sd*sd.', 1e-30);                % normalized correlation
[i, j] = ndgrid(1:numel(names));
writetable(table(names(i(:)), names(j(:)), K(:), C(:), 'VariableNames', ...
    {'row_signal','column_signal','covariance','correlation'}), ...
    fullfile(P.csv_dir,'chapter11_covariance.csv'));
writetable(table(names, mn, mx, ma, 'VariableNames', {'signal','min','max','max_abs'}), ...
    fullfile(P.csv_dir,'chapter11_signal_ranges.csv'));

% Word-length decision per signal group (delta = statistical safety factor)
delta = 2;                                  % bounded signals: peaks dominate, 2 sigma margin
grp  = {'in', {'x','d'};  'y', {'y','aFIR'};  'e', {'e'};
        'u', {'mue','dw0','dw1','dw2','dw3','dw4'};  'w', {'w0','w1','w2','w3','w4'}};
rows = {};
for g = 1:size(grp,1)
    idx = ismember(names, grp{g,2});
    A   = max(max(ma(idx)), delta*max(sd(idx)));
    I   = max(floor(log2(A)) + 2, 0);         % integer bits incl. sign, strict A strictly below 2^(I-1)
    for Wl = [16 14 12]
        rows(end+1,:) = {grp{g,1}, max(va(idx)), max(sd(idx)), max(ma(idx)), delta, A, ...
            I, Wl, Wl - I, sprintf('A=max(max|z|, %d sigma) gives %d integer bit(s) incl. sign', delta, I)};
    end
end
TD = cell2table(rows, 'VariableNames', {'signal_group','variance','std','max_abs','delta', ...
    'design_amplitude','integer_bits','total_bits','fractional_bits','rationale'});
writetable(TD, fullfile(P.csv_dir,'chapter11_wordlength_decision.csv'));
disp(TD(TD.total_bits==16, {'signal_group','max_abs','std','design_amplitude','integer_bits'}));

% Correlation map figure
f = figure('Position',[100 100 700 600]);
imagesc(C); colorbar; axis square; caxis([-1 1]);
set(gca,'XTick',1:numel(names),'XTickLabel',names,'YTick',1:numel(names),'YTickLabel',names);
xtickangle(90); title('Corrélation normalisée des nœuds (référence haute précision)');
exportgraphics(f, fullfile(P.fig_dir,'ch11_correlation.png'), 'Resolution', 200);
