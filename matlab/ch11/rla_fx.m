% rla_fx.m - Bit-accurate model of A2/A3 (same algorithm) with per-group formats
%   cfg.fmt.(g) = [W F] for groups g = in, y, e, u, w  (empty cfg means double precision)
%   cfg.rnd = 'trunc' | 'round',  cfg.ovf = 'sat' | 'wrap'
%   Returns outputs, weights, internal nodes z (Ns x K) and overflow counts.
function R = rla_fx(x, d, P, cfg)
    hp = isempty(cfg);
    Q  = @(v, g) quant(v, g);
    nov = struct('in',0,'y',0,'e',0,'u',0,'w',0);
    x = Q(x,'in'); d = Q(d,'in');
    Ns = P.Ns; N = P.N;
    y = zeros(Ns,1); e = zeros(Ns,1); W = zeros(Ns,N);
    z = zeros(Ns, 5 + 3*N + 1);      % [x d y e mue p0..p4 aFIR dw0..dw4 w0..w4]
    xv = zeros(N,1); wbuf = zeros(N,P.D2); ubuf = zeros(N,P.D1+P.LA-1);
    for n = 1:Ns
        xv   = [x(n); xv(1:end-1)];
        wd2  = wbuf(:,P.D2);
        p    = wd2 .* xv;  a = sum(p);
        y(n) = Q(a, 'y');
        e(n) = Q(d(n) - y(n), 'e');
        u    = Q(P.mu*e(n)*xv, 'u');
        uall = [u ubuf];
        s    = sum(uall(:, P.D1+1 : P.D1+P.LA), 2);
        w    = Q(wd2 + s, 'w');
        wbuf = [w wbuf(:,1:end-1)];  ubuf = uall(:,1:end-1);
        W(n,:) = w.';
        z(n,:) = [x(n) d(n) y(n) e(n) P.mu*e(n) p.' a s.' w.'];
    end
    R.y = y; R.e = e; R.w = W; R.z = z; R.nov = nov;
    R.names = [{'x','d','y','e','mue'}, compose('p%d',0:4), {'aFIR'}, ...
               compose('dw%d',0:4), compose('w%d',0:4)];

    function q = quant(v, g)
        if hp, q = v; return; end
        f = cfg.fmt.(g);
        [q, k] = qfix(v, f(1), f(2), cfg.rnd, cfg.ovf);
        nov.(g) = nov.(g) + k;
    end
end
