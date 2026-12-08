function fig3_membership()
%FIG3_MEMBERSHIP  Threshold criterion and graded membership (Fig. 2 of the paper).
%
%   Drawn for the temperature criterion of polymer flooding. The limits of
%   the membership are read from eor_catalog, so the figure follows the
%   code. The threshold is 93.3 C (200 F), Table 3 of Taber et al. (1997a).


S = fig_style();
C = eor_catalog();
ip = find(strcmp({C.methods.name}, 'Polymer'), 1);
assert(~isempty(ip), 'fig3_membership: the catalog has no Polymer entry');
t = C.methods(ip).memb.T;          % [x0 x1 x2 x3] on temperature

xLo = 20; xHi = 140;
T = linspace(xLo, xHi, 601)';
mu = arrayfun(@(x) trap(t, x), T);
Tgate = 93.3;                      % 200 F, Table 3 of Taber et al. (1997a)
g = double(T <= Tgate);

fh = fig_start(S.wCol, 62);
ax = axes('Position', [0.185 0.215 0.775 0.745]); hold(ax, 'on');

plot(T, g, '-', 'Color', S.grey, 'LineWidth', S.lw, ...
     'DisplayName', 'threshold');
plot(T, mu, '-', 'Color', S.col(2,:), 'LineWidth', S.lw + 0.4, ...
     'DisplayName', 'membership');

% the shoulders, named, but only the ones the axis actually shows
sh = {'x_0', 'x_1', 'x_2', 'x_3'};
for k = 1:4
    if isnan(t(k)) || t(k) <= xLo || t(k) >= xHi, continue; end
    plot([t(k) t(k)], [0 1], ':', 'Color', S.faint, 'LineWidth', 0.7, ...
         'HandleVisibility', 'off');
    text(t(k), -0.085, sprintf('%s = %g', sh{k}, t(k)), ...
         'HorizontalAlignment', 'center', 'FontSize', S.fsSmall, ...
         'Color', S.grey);
end

% the case the difference decides, which has to be one the two disagree on:
% inside the gate, where the membership is already discounting the method
Tc = 90; yc = trap(t, Tc);
plot(Tc, yc, 'o', 'MarkerSize', 4, 'MarkerFaceColor', S.col(2,:), ...
     'MarkerEdgeColor', 'none', 'HandleVisibility', 'off');
if Tc <= Tgate
    verdict = 'the criterion still passes it';
else
    verdict = 'the criterion rejects it';
end
lab = {sprintf('at %d %sC: passes,', Tc, char(176)); ...
       sprintf('membership %.2f', yc)};
% no leader: it crossed the membership curve, and an unparented line also
% walks into the legend as "data1"
xa = 98;
ya = 0.80;
text(xa, ya, lab, 'FontSize', S.fsSmall, 'Color', [0.25 0.25 0.25], ...
     'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');

xlabel(sprintf('Reservoir Temperature (%sC)', char(176)));
ylabel('Suitability');
ylim([-0.14 1.10]); xlim([xLo xHi]);
yticks(0:0.25:1);
legend('Location', 'west');   % southwest sat on the membership tail

% check that no annotation leaves the axes
h = setdiff(findall(ax, 'Type', 'text'), ...
            [get(ax,'XLabel') get(ax,'YLabel') get(ax,'Title')]);
for k = 1:numel(h)
    e = get(h(k), 'Extent');
    if e(1) < xLo - 2 || e(1) + e(3) > xHi + 2
        fprintf('  WARNING fig3: a label runs from %.0f to %.0f, outside [%d %d]\n', ...
                e(1), e(1) + e(3), xLo, xHi);
    end
end

fig_finish(fh, 'fig3_membership');
end

function y = trap(t, x)
x0 = t(1); x1 = t(2); x2 = t(3); x3 = t(4);
if isnan(x2) || isnan(x3)
    if x >= x1, y = 1; elseif x <= x0, y = 0; else, y = (x-x0)/(x1-x0); end
    return
end
if isnan(x0) || isnan(x1)
    if x <= x2, y = 1; elseif x >= x3, y = 0; else, y = (x3-x)/(x3-x2); end
    return
end
if x <= x0 || x >= x3
    y = 0;
elseif x >= x1 && x <= x2
    y = 1;
elseif x < x1
    y = (x - x0) / max(x1 - x0, eps);
else
    y = (x3 - x) / max(x3 - x2, eps);
end
end
