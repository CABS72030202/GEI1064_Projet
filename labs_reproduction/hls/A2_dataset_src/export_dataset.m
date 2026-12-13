% export_dataset.m - Write dataset x/d and A1_ref y/e as text for the HLS C testbench
here = fileparts(mfilename('fullpath'));
S = load(fullfile(here,'..','..','..','data','A1_ref.mat'));  % ref.x ref.d ref.y ref.e
r = S.ref;
fw = @(f,v) writematrix(v(:), fullfile(here,f), 'FileType','text');
fw('x.txt', r.x); fw('d.txt', r.d); fw('y_ref.txt', r.y); fw('e_ref.txt', r.e);
fprintf('exported %d samples\n', numel(r.x));
