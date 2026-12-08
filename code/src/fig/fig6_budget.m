function fig6_budget()
%FIG6_BUDGET  Design search on the coarse evaluator (Fig. 6 of the paper).
%
%   Left: best simulated NPV by search method at 6, 9 and 12 simulator
%   calls, from res_budget.mat. Right: the 10 designs of the random
%   sample, coloured by NPV.


S = fig_style();
here = fileparts(fileparts(fileparts(mfilename('fullpath'))));
Rb = load(fullfile(here, 'results', 'res_budget.mat')); R = Rb.R;

fh = fig_start(S.wFull, 76);

ax1 = subplot(1,2,1); hold(ax1, 'on');
rt = { 'pattern search',     R.Jdirect, R.capD, S.col(1,:), 'o-'; ...
       'proxy-nominated',    R.Jproxy,  R.capP, S.col(3,:), 's-'; ...
       'surrogate-nominated', R.Jsurr,  R.capS, S.col(2,:), 'd-' };
for k = 1:3
    y = rt{k,2}/1e6;
    plot(R.budgets, y, rt{k,5}, 'Color', rt{k,4}, 'LineWidth', S.lw, ...
         'MarkerSize', 5, 'MarkerFaceColor', rt{k,4}, ...
         'DisplayName', rt{k,1});
    cap = false(size(rt{k,3}));   % no open markers: the calls used are in Table 8
    if any(cap)
        plot(R.budgets(cap), y(cap), rt{k,5}(1), 'Color', rt{k,4}, ...
             'MarkerSize', 8, 'MarkerFaceColor', 'w', 'LineWidth', 1.1, ...
             'LineStyle', 'none', 'HandleVisibility', 'off');
    end
end
xlabel('Budget (Simulator Calls)');
ylabel('Best Simulated NPV (USD million)');
xlim([min(R.budgets)-1, max(R.budgets)+1]);
legend('Location', 'southeast');
title('Best design by search method');
grid on; set(ax1, 'GridAlpha', 0.08);

% why the proxy line is flat: it spent the cap, not the budget
yp = R.Jproxy(1)/1e6;
text(min(R.budgets), yp - 0.45, ...
     sprintf('%d designs simulated at every budget', R.VER_CAP), ...
     'HorizontalAlignment', 'left', 'FontSize', S.fsSmall, ...
     'Color', S.col(3,:));

ax2 = subplot(1,2,2); hold(ax2, 'on');
X = R.X; Y = R.Y/1e6;
sc = scatter(X(:,1), X(:,2), 40, Y, 'filled');
sc.MarkerEdgeColor = 'none';
% ten points in a small box leave no room for two floating labels, and
% both of the first attempts landed on a data point, so the two markers
% are named in a legend parked in the one empty corner instead
[~, ib] = max(Y);
plot(X(ib,1), X(ib,2), 'o', 'MarkerSize', 10, 'MarkerEdgeColor', [0.1 0.1 0.1], ...
     'LineWidth', 1.0, 'DisplayName', 'best of the 10');
plot(R.uDirect(1), R.uDirect(2), 'x', 'MarkerSize', 9, ...
     'Color', S.col(1,:), 'LineWidth', 1.4, 'DisplayName', 'pattern search, 13 calls');
sc.Annotation.LegendInformation.IconDisplayStyle = 'off';
lg2 = legend('Location', 'northwest');
lg2.ItemTokenSize = [10 10];
cb = colorbar('eastoutside');
cb.Label.String = 'NPV (USD million)';
colormap(ax2, parula);
xlabel('Slug Size (PV)');
ylabel('Concentration (fraction of 3.0 kg/m^3)');
title('The 10 sampled designs');
xlim([0 2.6]); ylim([0 1.12]);
grid on; set(ax2, 'GridAlpha', 0.08);

set(ax1, 'Position', [0.070 0.175 0.360 0.675]);
set(ax2, 'Position', [0.565 0.175 0.305 0.675]);
fig_finish(fh, 'fig6_budget');
end
