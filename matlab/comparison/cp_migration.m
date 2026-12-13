% cp_migration.m - Composition of the critical path of A0-A3
%   Reads the worst path of each synthesis/Ax/timing_paths.rpt (Vivado),
%   sums the delays by block type and draws a stacked bar chart.
clear; close all; clc;
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'common'));
P = project_params();
root  = fileparts(P.data_dir);
archs = {'A0','A1','A2','A3'};
cats  = {'reg','mult','add','err','upd'};
S = zeros(numel(archs), numel(cats));          % delay [ns] per architecture and block type

for a = 1:numel(archs)
    L = readlines(fullfile(root, 'synthesis', archs{a}, 'timing_paths.rpt'));
    k = find(contains(L, 'Location') & contains(L, 'Delay type'), 1);   % first (worst) path
    dash = find(startsWith(strtrim(L(k+1:end)), '-----')) + k;  % header, source clock, data path
    first = true;
    for i = dash(2)+1 : dash(3)-1                  % data path section
        t = regexp(L(i), '^\s+(.*?)\s+(-?\d+\.\d+)\s+(-?\d+\.\d+)\s+[rf]?\s*(\S*)\s*$', 'tokens', 'once');
        if isempty(t), continue; end           % cell name alone on its line
        c = block_type(t{4}, first);  first = false;
        S(a,c) = S(a,c) + str2double(t{2});
    end
end
disp(array2table(S, 'RowNames', archs, 'VariableNames', cats));

f = figure('Position', [100 100 900 420]);
% 10 ns line drawn first so bars and labels cover it
plot([0.4 4.6], [10 10], 'k--'); hold on;
b = bar(1:numel(archs), S, 'stacked', 'EdgeColor', 'w');
col = [0.62 0.62 0.62; 0.18 0.44 0.75; 0.50 0.70 0.90; 0.90 0.64 0.24; 0.75 0.22 0.17];
for c = 1:numel(b), b(c).FaceColor = col(c,:); end
text(0.45, 10.1, 'horloge visée : 10 ns', 'VerticalAlignment', 'bottom');
tot = sum(S, 2);
text(1:numel(archs), tot + 0.1, compose('%.2f ns', tot), 'HorizontalAlignment', 'center', ...
     'VerticalAlignment', 'bottom', ...
     'BackgroundColor', 'w', 'Margin', 1);   % white box hides the 10 ns line behind the A2 label
hold off; grid on; xlim([0.4 4.6]); ylim([0 15.5]);
set(gca, 'XTick', 1:numel(archs), 'XTickLabel', archs); ylabel('Délai du chemin critique [ns]');
% legend listed top to bottom, in the same order as the stacked blocks
legend(flip(b), flip({'Registre et routage', 'Multiplication du filtre', 'Additions du filtre', ...
        'Erreur', 'Mise à jour'}), 'Location', 'eastoutside');
exportgraphics(f, fullfile(P.fig_dir, 'cp_migration.png'), 'Resolution', 200);

function c = block_type(cell_path, first)
    % 1 reg, 2 FIR mult, 3 FIR add, 4 error, 5 weight update
    p = split(cell_path, '/');  p = strjoin(p(2:min(4, end)), '/');
    if first,                                                   c = 1;
    elseif contains(p, {'upd', 'lms_update', 'weight_update'}), c = 5;
    elseif contains(p, {'sub_e', 'conv_e', '/error'}),           c = 4;
    elseif ~isempty(regexp(p, '/fir/mult|_dut/mult', 'once')),  c = 2;
    elseif ~isempty(regexp(p, '/fir/|_dut/add', 'once')),       c = 3;
    else,                                                       c = 1;
    end
end
