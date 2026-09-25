function fig1_workflow()
%FIG1_WORKFLOW  The three layer workflow of the article.
%
%   Figure 1 has one job: show that the layers hand over to each other and
%   that each hand off narrows what the next layer must do. The narrowing is
%   carried by the counts printed under each box, every one of them read off
%   a table of the article: the inventory is the thirteen rows of Table 3,
%   the shortlist is the four campaigns of Section 6, the verified designs
%   are the five rows of Table 7, and the routes are the three columns of
%   Table 8.
%
%   Redrawn September 2026. The previous version asked rectangle() for a
%   translucent fill, which the print path ignores, so the boxes came out
%   fully saturated with dark text on top of them and the layer titles were
%   invisible because they were drawn in the fill colour. It also sized the
%   boxes by hand, so two labels hung outside their box. Both are fixed at
%   the source: fig_box measures the text and draws the box around it, and
%   fig_style computes an explicit light tint instead of asking for alpha.

S = fig_style();
fh = fig_start(S.wFull, 58);
ax = axes('Position', [0.02 0.02 0.96 0.96]); hold(ax, 'on');
% The data limits must be fixed BEFORE anything is drawn. Text Extent is
% reported in data units, so an axes still autoscaling returns a different
% width for the same string every time a new object changes the limits,
% and fig_box then measures each box in a different currency. That is what
% collapsed every box after the first on the first attempt at this redraw.
axis(ax, [0 1 0 1]); axis(ax, 'off');
set(ax, 'XLimMode', 'manual', 'YLimMode', 'manual');

lay = struct( ...
  'title', {'Selection', 'Simulation', 'Surrogates'}, ...
  'sub',   {{'gates, then scores'; 'AHP, TOPSIS check'}, ...
            {'shortlist, one budget'; 'null test per claim'}, ...
            {'search the cheap model'; 'verify every optimum'}}, ...
  'flow',  {'13 methods \rightarrow 4 campaigns', ...
            '4 campaigns \rightarrow 5 designs', ...
            '3 routes \rightarrow 3 budgets'});

xc = [0.18 0.50 0.82];
yc = 0.66;
B = zeros(3, 4);
for k = 1:3
    B(k,:) = fig_box(xc(k), yc, lay(k).title, lay(k).sub, S.col(k,:), S, ...
                     'fill', 0.09, 'fsTitle', S.fs + 1, 'pad', 0.014);
    text(xc(k), B(k,2) - 0.055, lay(k).flow, 'HorizontalAlignment', 'center', ...
         'FontSize', S.fsSmall, 'Color', S.col(k,:), 'FontAngle', 'italic', ...
         'FontName', S.font);
end
for k = 1:2
    xa = B(k,1) + B(k,3) + 0.008;
    xb = B(k+1,1) - 0.008;
    fig_arrow([xa yc], [xb yc], S);
end

% the verification harness underneath, touching all three
fig_box(0.50, 0.14, '', ...
        {'closed loop verification: every printed number read back from the stored run'}, ...
        S.grey, S, 'fill', 0.0, 'dash', true, 'textcol', [0.3 0.3 0.3], ...
        'lwd', 0.9, 'pad', 0.016);

% a box that has grown past its neighbour is the failure this redraw is
% meant to end, so it is reported rather than left for the eye
for k = 1:2
    if B(k,1) + B(k,3) >= B(k+1,1)
        fprintf('  WARNING fig1: box %d overlaps box %d, shorten a label\n', ...
                k, k+1);
    end
end

fig_finish(fh, 'fig1_workflow');
end
