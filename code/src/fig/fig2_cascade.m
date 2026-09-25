function fig2_cascade()
%FIG2_CASCADE  The sandstone cascade as a decision tree.
%
%   Figure 2 is the article's answer to the operator's question, drawn so it
%   can be followed without the text: enter at the top with the property
%   vector, branch on viscosity, then on the pressure window, and arrive at
%   an ordered shortlist.
%
%   Redrawn September 2026. Every box in the previous version was given a
%   width by hand and had its label centred inside it, so six labels ran out
%   past their own borders and the gas and chemical boxes overprinted each
%   other in the middle of the figure. The thermal branch also reached the
%   shortlist along a diagonal that cut through the rest of the tree. Here
%   fig_box measures each label and draws the box around it, the thermal
%   branch runs down the left margin and turns, and the layout is checked
%   for overlap before the file is written.
%
%   The first branch carries no number. Section 5.3 argues that it is a
%   comparison and not a threshold, so a cut drawn on the arrows would be a
%   lookup the text declines to make; the labels state the comparison
%   instead. The scale behind it, 1,000 cp, is where the steam entry of
%   eor_catalog.m reaches full suitability on viscosity, and it is the
%   caption that says so.

THERM_WAY = 'beyond polymer';
CHEM_WAY  = 'within polymer';

S = fig_style();
fh = fig_start(S.wFull, 120);
ax = axes('Position', [0.02 0.02 0.96 0.96]); hold(ax, 'on');
% The data limits must be fixed BEFORE anything is drawn. Text Extent is
% reported in data units, so an axes still autoscaling returns a different
% width for the same string every time a new object changes the limits,
% and fig_box then measures each box in a different currency. That is what
% collapsed every box after the first on the first attempt at this redraw.
axis(ax, [0 1 0 1]); axis(ax, 'off');
set(ax, 'XLimMode', 'manual', 'YLimMode', 'manual');

dark = [0.20 0.20 0.20];
B = struct();

B.entry = fig_box(0.50, 0.950, '', {'reservoir property vector'}, S.col(1,:), S, ...
                  'fill', 0.10, 'fsTitle', S.fs);
B.zero  = fig_box(0.50, 0.860, '', {'step zero: optimize the waterflood first'}, ...
                  S.grey, S, 'fill', 0.0, 'textcol', [0.3 0.3 0.3]);
B.visc  = fig_box(0.50, 0.762, '', {'oil viscosity at reservoir temperature'}, ...
                  dark, S, 'fill', 0.0);

B.therm = fig_box(0.165, 0.590, 'thermal ladder', ...
                  {'CSS, steam drive, SAGD'; 'combustion where steam'; ...
                   'cannot deliver the heat'; 'screened, not simulated'}, ...
                  S.col(5,:), S, 'fill', 0.07);
B.press = fig_box(0.690, 0.605, '', {'reservoir pressure against MMP'}, ...
                  dark, S, 'fill', 0.0);

B.gas   = fig_box(0.550, 0.405, 'gas leads', ...
                  {'miscible gas'; 'WAG by default'; 'foam on override'}, ...
                  S.col(1,:), S, 'fill', 0.08, 'minw', 0.235);
B.chem  = fig_box(0.835, 0.405, 'chemical leads', ...
                  {'polymer first'; 'then surfactant'; 'ASP through its gates'; ...
                   'low salinity overlay'}, ...
                  S.col(2,:), S, 'fill', 0.08, 'minw', 0.235);

B.order = fig_box(0.690, 0.215, '', ...
                  {'conformance before displacement efficiency'}, ...
                  S.col(4,:), S, 'fill', 0.08);
B.exit  = fig_box(0.500, 0.070, '', ...
                  {'shortlist of at most three, to simulation'}, ...
                  [0.15 0.15 0.15], S, 'fill', 0.10, 'fsTitle', S.fs);

bot = @(b) [b(1) + b(3)/2, b(2)];
top = @(b) [b(1) + b(3)/2, b(2) + b(4)];

fig_arrow(bot(B.entry), top(B.zero), S);
fig_arrow(bot(B.zero),  top(B.visc), S);

fig_arrow([0.42 B.visc(2)], top(B.therm), S, THERM_WAY);
fig_arrow([0.58 B.visc(2)], top(B.press), S, CHEM_WAY);

fig_arrow([0.60 B.press(2)], top(B.gas),  S, 'above', 'l');
fig_arrow([0.80 B.press(2)], top(B.chem), S, 'below');

fig_arrow(bot(B.gas),   [B.order(1) + 0.10, B.order(2) + B.order(4)], S);
fig_arrow(bot(B.chem),  [B.order(1) + B.order(3) - 0.10, B.order(2) + B.order(4)], S);
fig_arrow(bot(B.order), [B.exit(1) + B.exit(3) - 0.08, B.exit(2) + B.exit(4)], S);

% the thermal branch reaches the shortlist down the left margin and turns,
% so it crosses nothing
xL = B.therm(1) + B.therm(3)/2;
yE = B.exit(2) + B.exit(4)/2;
line([xL xL], [B.therm(2) yE], 'Color', S.grey, 'LineWidth', 0.9);
fig_arrow([xL yE], [B.exit(1) - 0.004, yE], S);

% overlap is the failure this redraw exists to end, so it is checked
names = fieldnames(B);
for i = 1:numel(names)
    for j = i+1:numel(names)
        a = B.(names{i}); b = B.(names{j});
        ox = min(a(1)+a(3), b(1)+b(3)) - max(a(1), b(1));
        oy = min(a(2)+a(4), b(2)+b(4)) - max(a(2), b(2));
        if ox > 0 && oy > 0
            fprintf('  WARNING fig2: %s overlaps %s by %.3f x %.3f\n', ...
                    names{i}, names{j}, ox, oy);
        end
    end
    a = B.(names{i});
    if a(1) < 0 || a(2) < 0 || a(1)+a(3) > 1 || a(2)+a(4) > 1
        fprintf('  WARNING fig2: %s runs off the canvas\n', names{i});
    end
end

fig_finish(fh, 'fig2_cascade');
end
