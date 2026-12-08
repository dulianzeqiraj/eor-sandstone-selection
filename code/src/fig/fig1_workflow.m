function fig1_workflow()
%FIG1_WORKFLOW  Structure of the workflow (Fig. 1 of the paper).
%
%   Three boxes: the screening layer, the simulation layer and the
%   design-search experiment, with what each one passes to the next.
%   fig_box measures each label and draws the box around it, and
%   fig_style computes a light tint for the fill.


S = fig_style();
fh = fig_start(S.wFull, 58);
ax = axes('Position', [0.02 0.02 0.96 0.96]); hold(ax, 'on');
% The data limits must be fixed BEFORE anything is drawn. Text Extent is
% reported in data units, so an axes still autoscaling returns a different
% width for the same string every time a new object changes the limits,
% and fig_box would then measure each box on a different scale.
axis(ax, [0 1 0 1]); axis(ax, 'off');
set(ax, 'XLimMode', 'manual', 'YLimMode', 'manual');

lay = struct( ...
  'title', {'Screening', 'Simulation', 'Design search'}, ...
  'sub',   {{'criteria, then scores'; 'AHP weights, TOPSIS'}, ...
            {'one waterflood reference'; 'same wells and limits'}, ...
            {'coarse 23-step model'; 'every design simulated'}}, ...
  'flow',  {'10 methods scored', ...
            '3 compared, 1 attempted', ...
            '4 search methods, calls counted'});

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
        {'reported numbers checked against the stored results'}, ...
        S.grey, S, 'fill', 0.0, 'dash', true, 'textcol', [0.3 0.3 0.3], ...
        'lwd', 0.9, 'pad', 0.016);

% report a box that overlaps its neighbour
for k = 1:2
    if B(k,1) + B(k,3) >= B(k+1,1)
        fprintf('  WARNING fig1: box %d overlaps box %d, shorten a label\n', ...
                k, k+1);
    end
end

fig_finish(fh, 'fig1_workflow');
end
