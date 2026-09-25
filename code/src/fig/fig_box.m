function B = fig_box(xc, yc, ttl, lines, col, S, varargin)
%FIG_BOX  A labelled box measured around its own text.
%
%   B = fig_box(xc, yc, ttl, lines, col, S, ...) centres a bold title and a
%   block of normal weight lines on (xc, yc), measures what MATLAB actually
%   rendered, and draws the box around that. Returns [x y w h] so an arrow
%   can be anchored to an edge rather than to a guess.
%
%   This exists because MATLAB text does not wrap and does not report its
%   width until it is drawn. The old figures picked a box width by hand and
%   centred a string in it, so any string wider than the guess hung outside
%   the box on both sides. Every overflow in Figures 1 and 2 was that.
%
%   Name value options: 'fs' body size, 'fsTitle' title size, 'fill' tint
%   fraction toward the colour (0 is white), 'pad' padding in axes units,
%   'minw' a floor on the width, 'edge' the edge colour, 'textcol' the body
%   text colour, 'dash' for a dashed edge.

p = struct('fs', S.fs, 'fsTitle', S.fs, 'fill', 0.10, 'pad', 0.012, ...
           'minw', 0, 'edge', col, 'textcol', [0.15 0.15 0.15], ...
           'dash', false, 'lwd', 1.1);
for k = 1:2:numel(varargin), p.(varargin{k}) = varargin{k+1}; end

if ischar(lines), lines = {lines}; end
if isempty(ttl), nTtl = 0; else, nTtl = 1; end
nL = numel(lines);

% one probe tells us the line pitch at this font size in axes units
hp = text(xc, yc, 'Hg', 'FontSize', p.fs, 'FontName', S.font, ...
          'Visible', 'off');
pitch = 1.32 * hp.Extent(4);
delete(hp);
if nTtl
    ht = text(xc, yc, 'Hg', 'FontSize', p.fsTitle, 'FontName', S.font, ...
              'FontWeight', 'bold', 'Visible', 'off');
    pitchT = 1.40 * ht.Extent(4);
    delete(ht);
else
    pitchT = 0;
end

totH = nTtl * pitchT + nL * pitch;
yTop = yc + totH/2;

% measure every line without showing it
h = gobjects(0);
yy = yTop;
if nTtl
    yy = yy - pitchT/2;
    h(end+1) = text(xc, yy, ttl, 'FontSize', p.fsTitle, 'FontName', S.font, ...
                    'FontWeight', 'bold', 'HorizontalAlignment', 'center', ...
                    'VerticalAlignment', 'middle', 'Visible', 'off');
    yy = yy - pitchT/2;
end
for j = 1:nL
    yy = yy - pitch/2;
    h(end+1) = text(xc, yy, lines{j}, 'FontSize', p.fs, 'FontName', S.font, ...
                    'HorizontalAlignment', 'center', ...
                    'VerticalAlignment', 'middle', 'Visible', 'off'); %#ok<AGROW>
    yy = yy - pitch/2;
end
w = 0;
for j = 1:numel(h), w = max(w, h(j).Extent(3)); end
delete(h);

w = max(w + 2*p.pad, p.minw);
hh = totH + 2*p.pad*0.8;
x = xc - w/2;
y = yc - hh/2;

ls = '-'; if p.dash, ls = '--'; end
rectangle('Position', [x y w hh], 'Curvature', 0.12, ...
          'EdgeColor', p.edge, 'LineWidth', p.lwd, 'LineStyle', ls, ...
          'FaceColor', S.tint(col, p.fill));

yy = yc + totH/2;
if nTtl
    yy = yy - pitchT/2;
    text(xc, yy, ttl, 'FontSize', p.fsTitle, 'FontName', S.font, ...
         'FontWeight', 'bold', 'HorizontalAlignment', 'center', ...
         'VerticalAlignment', 'middle', 'Color', col);
    yy = yy - pitchT/2;
end
for j = 1:nL
    yy = yy - pitch/2;
    text(xc, yy, lines{j}, 'FontSize', p.fs, 'FontName', S.font, ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
         'Color', p.textcol);
    yy = yy - pitch/2;
end

B = [x y w hh];
end
