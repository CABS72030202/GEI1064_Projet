% export_results.m - Align MATLAB and Model Composer results, compute metrics,
% write the signals/weights CSV files and the mandatory figures.
%   arch : 'A0' ... 'A3'      name : CSV prefix (e.g. 'A1_LMS')
%   ref  : MATLAB reference (x, d, y, e, w)
%   mc   : Model Composer results (y_mc, e_mc, w_mc from To Workspace)
function M = export_results(arch, name, ref, mc, P)
    Ns = P.Ns;
    y_mc = mc.y_mc(:);
    % Latency: shift L that minimizes the output mismatch
    Ls = 0:20; err = inf(size(Ls));
    for i = 1:numel(Ls)
        if numel(y_mc) >= Ls(i)+Ns
            err(i) = mean((ref.y - y_mc(1+Ls(i):Ls(i)+Ns)).^2);
        end
    end
    [~, i] = min(err); L = Ls(i);
    y_mc = y_mc(1+L:L+Ns);
    M.L = L;
    M.y = val_metrics(ref.y, y_mc);
    fprintf('%s: latency L = %d cycles\n', arch, L);
    fprintf('%s: Emax_y = %.3g  MAE_y = %.3g  MSE_y = %.3g\n', arch, M.y.Emax, M.y.MAE, M.y.MSE);

    T = table((1:Ns).', ref.x, ref.d, ref.y, y_mc, abs(ref.y - y_mc), ...
        'VariableNames', {'n','x','d','y_matlab','y_mc','abs_dy'});
    adaptive = ~isempty(ref.e);
    if adaptive
        e_mc = mc.e_mc(:);  e_mc = e_mc(1+L:L+Ns);
        w_mc = mc.w_mc;     w_mc = w_mc(1+L:L+Ns,:);
        M.e = val_metrics(ref.e, e_mc);
        M.w = val_metrics(ref.w, w_mc);
        M.conv_matlab = conv_metrics(ref.e, P);
        M.conv_mc     = conv_metrics(e_mc, P);
        fprintf('%s: Emax_e = %.3g  MSE_e = %.3g  Ew_max = %.3g\n', arch, M.e.Emax, M.e.MSE, M.w.Emax);
        fprintf('%s: Ew_k,max = [%s]\n', arch, sprintf(' %.3g', M.w.Ek));
        fprintf('%s (MC): MSE_start = %.5f  MSE_ss = %.6f  Ge = %.2f dB\n', arch, ...
            M.conv_mc.MSE_start, M.conv_mc.MSE_ss, M.conv_mc.Ge);
        T.e_matlab = ref.e; T.e_mc = e_mc; T.abs_de = abs(ref.e - e_mc);
        TW = array2table([(1:Ns).' ref.w w_mc], 'VariableNames', ...
            [{'n'}, compose('w%d_matlab',0:4), compose('w%d_mc',0:4)]);
        writetable(TW, fullfile(P.csv_dir, [name '_weights.csv']));
    end
    writetable(T, fullfile(P.csv_dir, [name '_signals.csv']));
    save(fullfile(P.data_dir, [arch '_metrics.mat']), 'M');
    if ~adaptive, w_mc = []; end
    make_figures(arch, ref, y_mc, w_mc, T, adaptive, P);
end

function make_figures(arch, ref, y_mc, w_mc, T, adaptive, P)
    if ~exist(P.fig_dir,'dir'), mkdir(P.fig_dir); end
    n = (1:P.Ns).';
    % Output: zoom on the first 100 samples, then |dy| over the full run
    f = figure('Position',[100 100 900 520]);
    subplot(3,1,[1 2]); k = 1:100;
    plot(n(k), ref.d(k), 'ko', n(k), ref.y(k), 'b-', n(k), y_mc(k), 'r--');
    legend('d(n)','y(n) MATLAB','y(n) Model Composer','Location','southoutside','Orientation','horizontal');
    grid on; xlabel('n'); ylabel('Amplitude'); title([arch ' - sortie (100 premiers échantillons)']);
    subplot(3,1,3); plot(n, T.abs_dy, 'b-'); ylim([-0.01 0.01]); grid on;
    xlabel('n'); ylabel('|\Delta y(n)|'); title('|y_{MATLAB}(n) - y_{MC}(n)|');
    exportgraphics(f, fullfile(P.fig_dir, [arch '_output.png']), 'Resolution', 200);
    f = figure('Position',[100 100 900 250]);
    plot(n, T.abs_dy); grid on; xlabel('n'); ylabel('|\Delta y(n)|');
    title([arch ' - |y^{MATLAB} - y^{MC}|']);
    exportgraphics(f, fullfile(P.fig_dir, [arch '_abs_dy.png']), 'Resolution', 200);
    if ~adaptive, return; end
    f = figure('Position',[100 100 900 300]);
    plot(n, ref.e, 'b-', n, T.e_mc, 'r--'); grid on;
    legend('e^{MATLAB}(n)','e^{MC}(n)'); xlabel('n'); ylabel('e(n)');
    title([arch ' - erreur']);
    exportgraphics(f, fullfile(P.fig_dir, [arch '_error.png']), 'Resolution', 200);
    f = figure('Position',[100 100 900 300]);
    semilogy(n, movmean(ref.e.^2, 20), 'b-', n, movmean(T.e_mc.^2, 20), 'r--'); grid on;
    legend('MATLAB','MC'); xlabel('n'); ylabel('moyenne glissante de e^2 (20 éch.)');
    title([arch ' - erreur quadratique']);
    exportgraphics(f, fullfile(P.fig_dir, [arch '_mse.png']), 'Resolution', 200);
    f = figure('Position',[100 100 900 300]); hold on; c = lines(5);
    for k = 1:5
        plot(n, ref.w(:,k), '-', 'Color', c(k,:), 'DisplayName', sprintf('w_%d MATLAB',k-1));
        plot(n, w_mc(:,k), '--', 'Color', c(k,:), 'DisplayName', sprintf('w_%d MC',k-1));
    end
    hold off; grid on; xlabel('n'); ylabel('w_k(n)');
    legend('Location','eastoutside'); title([arch ' - coefficients']);
    exportgraphics(f, fullfile(P.fig_dir, [arch '_weights.png']), 'Resolution', 200);
end
