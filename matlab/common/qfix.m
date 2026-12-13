% qfix.m - Fixed-point quantization matching Model Composer Convert/Cast
%   v    : real values
%   W, F : word length and fractional bits (signed)
%   rnd  : 'trunc' (floor) or 'round' (half away from zero)
%   ovf  : 'sat' (saturate) or 'wrap' (two's complement wrap)
%   nov  : number of overflow events
function [q, nov] = qfix(v, W, F, rnd, ovf)
    if nargin < 4, rnd = 'trunc'; end
    if nargin < 5, ovf = 'sat';   end
    s = v * 2^F;
    if strcmp(rnd, 'round')
        s = round(s);
    else
        s = floor(s);
    end
    lo = -2^(W-1); hi = 2^(W-1) - 1;
    over = (s < lo) | (s > hi);
    nov = sum(over(:));
    if strcmp(ovf, 'wrap')
        s = mod(s - lo, 2^W) + lo;
    else
        s = min(max(s, lo), hi);
    end
    q = s / 2^F;
end
