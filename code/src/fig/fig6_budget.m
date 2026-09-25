function fig6_budget()
%FIG6_BUDGET  The equal budget experiment, and the ridge that explains it.
%
%   The left panel is the best verified value each route reaches at each
%   budget; the right panel is the Latin hypercube library the surrogate
%   learns from, coloured by value, which is where the flatness of the
%   objective is visible before any optimizer is chosen.
%
%   September 2026: sized to the SPE full page width and relettered. The
%   proxy line is also annotated with the verification cap it ran into,
%   read from the stored result rather than typed, because a line that is
%   flat across three budgets invites exactly that question and the answer
%   is that the route spent the cap and not the budget at all three.

S = fig_style();
here = fileparts(fileparts(fileparts(mfilename('fullpath'))));
Rb = load(fullfile(here, 'results', 'res_budget.mat')); R = Rb.R;

fh = fig_start(S.wFull, 76);

ax1 = subplot(1,2,1); hold(ax1, 'on');
rt = { 'direct search',      R.Jdirect, R.capD, S.col(1,:), 'o-'; ...
       'physics proxy',      R.Jproxy,  R.capP, S.col(3,:), 's-'; ...
       'learned surrogate',  R.Jsurr,   R.capS, S.col(2,:), 'd-' };
for k = 1:3
    y = rt{k,2}/1e6;
    plot(R.budgets, y, rt{k,5}, 'Color', rt{k,4}, 'LineWidth', S.lw, ...
         'MarkerSize', 5, 'MarkerFaceColor', rt{k,4}, ...
         'DisplayName', rt{k,1});
    cap = logical(rt{k,3});
    if any(cap)
        plot(R.budgets(cap), y(cap), rt{k,5}(1), 'Color', rt{k,4}, ...
             'MarkerSize', 8, 'MarkerFaceColor', 'w', 'LineWidth', 1.1, ...
             'LineStyle', 'none', 'HandleVisibility', 'off');
    end
end
xlabel('Budget (simulator calls)');
ylabel('Best Verified Value (million USD)');
xlim([min(R.budgets)-1, max(R.budgets)+1]);
legend('Location', 'southeast');
title('Open markers are lower bounds');
grid on; set(ax1, 'GridAlpha', 0.08);

% why the proxy line is flat: it spent the cap, not the budget
yp = R.Jproxy(1)/1e6;
text(min(R.budgets), yp - 0.45, ...
     sprintf('%d verified designs at every budget', R.VER_CAP), ...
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
     'LineWidth', 1.0, 'DisplayName', 'best of the ten');
plot(R.uDirect(1), R.uDirect(2), 'x', 'MarkerSize', 9, ...
     'Color', S.col(1,:), 'LineWidth', 1.4, 'DisplayName', 'direct optimum');
sc.Annotation.LegendInformation.IconDisplayStyle = 'off';
lg2 = legend('Location', 'northwest');
lg2.ItemTokenSize = [10 10];
cb = colorbar('eastoutside');
cb.Label.String = 'Value (million USD)';
colormap(ax2, parula);
xlabel('Slug Size (PV)');
ylabel('Concentration (fraction of declared)');
title('The library the surrogate learns from');
xlim([0 2.6]); ylim([0 1.12]);
grid on; set(ax2, 'GridAlpha', 0.08);

set(ax1, 'Position', [0.070 0.175 0.360 0.675]);
set(ax2, 'Position', [0.565 0.175 0.305 0.675]);
fig_finish(fh, 'fig6_budget');
end
