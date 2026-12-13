% project_params.m - Common parameters of the session project (A0-A3)
function P = project_params()
    P.Ns    = 2000;           % number of samples
    P.N     = 5;              % filter length (taps)
    P.mu    = 0.25;           % LMS step size
    P.D1    = 5;              % RLA delay on error feedback
    P.D2    = 3;              % RLA delay in weight-update loop
    P.LA    = 3;              % RLA sum-relaxation length (LA = D2)
    P.SNR   = 30;             % channel SNR [dB]
    P.seed  = 1;              % random seed
    P.h     = [0.5976; 0.02873; -0.1360; 0.02210; 0.00964];  % channel (Lab A1)
    P.W     = 16;             % word length of main signals (P0)
    P.F     = 14;             % fractional bits of main signals (P0)
    P.Ts    = 50e-9;          % sampling period [s]
    P.win_start = 1:200;      % convergence window (start)
    P.win_ss    = 1801:2000;  % convergence window (steady state)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    P.data_dir = fullfile(root, 'data');
    P.csv_dir  = fullfile(root, 'data', 'csv');
    P.fig_dir  = fullfile(root, 'figures');
end
