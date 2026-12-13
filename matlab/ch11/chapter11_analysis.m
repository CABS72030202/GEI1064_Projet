% chapter11_analysis.m - Chapter 11 study: statistics, covariance, word-length
%   decision and precision metrics of P0/P1/P2 (report section 9).
%
%   Outputs: chapter11_statistics.csv, chapter11_covariance.csv,
%   chapter11_signal_ranges.csv, chapter11_wordlength_decision.csv,
%   chapter11_precision.csv, chapter11_signal_formats.csv
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'common'));
P = project_params();
if ~exist(fullfile(P.data_dir, 'dataset.mat'), 'file')
    run(fullfile(here, '..', 'common', 'gen_dataset.m'));   % official dataset
end
run(fullfile(fileparts(which('chapter11_analysis')), 'ch11_statistics.m'));    % HP reference, statistics, word lengths
run(fullfile(fileparts(which('chapter11_analysis')), 'ch11_precision.m'));     % P0, P1, P2 and stress cases
