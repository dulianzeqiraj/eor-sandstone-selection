function fig3_membership()
%FIG3_MEMBERSHIP  A gate and a graded membership on the same axis.
%
%   Figure 3 makes the difference between the two visible on one property,
%   temperature against the polymer window. The gate is the cliff the
%   classical screens impose; the membership is the slope the graded layer
%   replaces it with. The curves are the ones the released catalog actually
%   uses, read from eor_catalog rather than redrawn by hand, so the figure
%   cannot drift from the code.
%
%   Redrawn September 2026 at the SPE single column width. Two things were
%   wrong in the shipped version and both were clipping: a shoulder label
%   was drawn at its own temperature even when that temperature lay outside
%   the axis, so "x_0 = 0" hung off the left edge of the canvas, and the
%   annotation for the 96 degree case ran off the right edge and lost its
%   last word. Labels are now placed only where there is room for them, and
%   the annotation is anchored inside the axes and checked.

S = fig_style();
C = eor_catalog();
ip = find(strcmp({C.methods.name}, 'Polymer'), 1);
assert(~isempty(ip), 'fig3_membership: the catalog has no Polymer entry');
t = C.methods(ip).memb.T;          % [x0 x1 x2 x3] on temperature

xLo = 20; xHi = 140;
T = linspace(xLo, xHi, 601)';
mu = arrayfun(@(x) trap(t, x), T);
g = double(T <= t(4));

fh = fig_start(S.wCol, 62);
ax = axes('Position', [0.185 0.215 0.775 0.745]); hold(ax, 'on');

plot(T, g, '-', 'Color', S.grey, 'LineWidth', S.lw, ...
     'DisplayName', 'classical gate');
plot(T, mu, '-', 'Color', S.col(2,:), 'LineWidth', S.lw + 0.4, ...
     'DisplayName', 'graded membership');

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
if Tc <= t(4)
    verdict = 'the gate still passes it';
else
    verdict = 'the gate rejects it';
end
lab = {sprintf('%d %sC: %s,', Tc, char(176), verdict); ...
       sprintf('the membership scores %.2f', yc)};
% no leader: it crossed the membership curve, and an unparented line also
% walks into the legend as "data1"
xa = 0.50*xLo + 0.50*xHi;
ya = 0.80;
text(xa, ya, lab, 'FontSize', S.fsSmall, 'Color', [0.25 0.25 0.25], ...
     'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');

xlabel(sprintf('Reservoir Temperature (%sC)', char(176)));
ylabel('Suitability');
ylim([-0.14 1.10]); xlim([xLo xHi]);
yticks(0:0.25:1);
legend('Location', 'west');   % southwest sat on the membership tail

% an annotation that leaves the axes is the failure this redraw ends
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
