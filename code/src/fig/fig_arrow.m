function fig_arrow(p1, p2, S, lab, side)
%FIG_ARROW  An arrow in axes coordinates, with an optional edge label.
%
%   annotation() places arrows in figure coordinates, so an arrow drawn to
%   match a box moves away from it the moment the axes change. Drawing the
%   shaft and the head as ordinary graphics in the same data units as the
%   boxes keeps them together, which is the whole reason the schematic
%   figures are redrawn.
%
%   side is 'l' or 'r' and puts the label clear of the shaft on that side;
%   the default keeps the old behaviour of nudging it up and right.

if nargin < 4, lab = ''; end
if nargin < 5, side = 'r'; end

d = p2 - p1;
L = hypot(d(1), d(2));
if L == 0, return; end
u = d / L;
n = [-u(2), u(1)];

hl = min(0.022, 0.30 * L);          % head length in axes units
hw = 0.40 * hl;                      % half width of the head
base = p2 - hl * u;

line([p1(1) base(1)], [p1(2) base(2)], 'Color', S.grey, 'LineWidth', 0.9);
patch('XData', [p2(1), base(1) + hw*n(1), base(1) - hw*n(1)], ...
      'YData', [p2(2), base(2) + hw*n(2), base(2) - hw*n(2)], ...
      'FaceColor', S.grey, 'EdgeColor', 'none');

if ~isempty(lab)
    m = (p1 + p2) / 2;
    off = 0.013;
    if side == 'l'
        q = m - off * n; ha = 'right';
    else
        q = m + off * n; ha = 'left';
    end
    % the label always steps off the shaft along its normal, never sits on
    % it: on a sloped shaft the old version offset straight up, which put
    % the word on top of the line it was labelling
    if abs(u(1)) < 0.2
        text(q(1), q(2), lab, 'FontSize', S.fsSmall, 'Color', S.grey, ...
             'FontName', S.font, 'HorizontalAlignment', ha, ...
             'VerticalAlignment', 'middle');
    else
        q = m + 1.6 * off * n * sign(n(2) + eps);
        text(q(1), q(2), lab, 'FontSize', S.fsSmall, 'Color', S.grey, ...
             'FontName', S.font, 'HorizontalAlignment', 'center', ...
             'VerticalAlignment', 'bottom');
    end
end
end
