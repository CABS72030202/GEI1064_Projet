% val_metrics.m - Validation metrics between a reference and a DUT sequence
%   ref, dut : column vectors (or matrices for weights, one column per tap)
%   L        : latency of dut relative to ref (dut(n+L) <-> ref(n))
function M = val_metrics(ref, dut, L)
    if nargin < 3, L = 0; end
    n   = size(ref,1) - L;
    dif = ref(1:n,:) - dut(1+L:n+L,:);
    M.Emax = max(abs(dif(:)));
    M.MAE  = mean(abs(dif(:)));
    M.MSE  = mean(dif(:).^2);
    M.Ek   = max(abs(dif), [], 1);    % per column (weights)
    M.diff = dif;
end
