% conv_metrics.m - Convergence metrics (MSE_start, MSE_ss, Ge) of an error signal
function C = conv_metrics(e, P)
    C.MSE_start = mean(e(P.win_start).^2);
    C.MSE_ss    = mean(e(P.win_ss).^2);
    C.Ge        = 10*log10(C.MSE_start / C.MSE_ss);
end
