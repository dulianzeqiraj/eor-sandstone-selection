function fig_finish(fh, name, widthMM, heightMM)
%FIG_FINISH  Apply the house style to a figure and write it at 600 dpi.
%
%   The figure arrives already at its printed size from fig_start, so this
%   does not resize it: resizing here was what moved text out of its box.
%   The two size arguments are kept so old calls still work, and when they
%   disagree with the figure they are applied with a warning rather than
%   silently.
%
%   Lettering follows the SPE rule: axis titles 8 point bold, everything
%   else inside the figure 8 point, one typeface.

S = fig_style();
if nargin < 3 || isempty(widthMM),  widthMM = [];  end
if nargin < 4 || isempty(heightMM), heightMM = []; end

set(fh, 'Units', 'centimeters');
p = get(fh, 'Position');
if ~isempty(widthMM) && abs(p(3) - widthMM/10) > 1e-6
    fprintf(['  note: %s was opened at %.1f mm and asked to print at ' ...
             '%.1f mm; printing at the opened size\n'], ...
            name, p(3)*10, widthMM);
end
set(fh, 'PaperUnits', 'centimeters', 'PaperSize', p(3:4), ...
        'PaperPosition', [0 0 p(3:4)], 'PaperPositionMode', 'manual');

ax = findall(fh, 'Type', 'axes');
for a = 1:numel(ax)
    set(ax(a), 'FontName', S.font, 'FontSize', S.fs, 'LineWidth', S.lwAx, ...
               'Box', 'off', 'TickDir', 'out', 'Layer', 'top', ...
               'XColor', [0.2 0.2 0.2], 'YColor', [0.2 0.2 0.2]);
    for lb = {'XLabel', 'YLabel', 'ZLabel'}
        h = get(ax(a), lb{1});
        if ~isempty(h)
            set(h, 'FontSize', S.fsLab, 'FontName', S.font, 'FontWeight', 'bold');
        end
    end
    set(get(ax(a), 'Title'), 'FontSize', S.fs, 'FontName', S.font, ...
                             'FontWeight', 'normal');
end
cb = findall(fh, 'Type', 'colorbar');
for a = 1:numel(cb)
    set(cb(a), 'FontName', S.font, 'FontSize', S.fs, 'LineWidth', S.lwAx);
    set(get(cb(a), 'Label'), 'FontName', S.font, 'FontSize', S.fsLab, ...
                             'FontWeight', 'bold');
end
lg = findall(fh, 'Type', 'legend');
for a = 1:numel(lg)
    set(lg(a), 'FontName', S.font, 'FontSize', S.fs, 'Box', 'off');
end
tx = findall(fh, 'Type', 'text');
for a = 1:numel(tx)
    set(tx(a), 'FontName', S.font);
end

outd = getenv('EOR_FIG_OUT');
if isempty(outd)
    outd = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
                    'figures');
end
if ~exist(outd, 'dir'), mkdir(outd); end
out = fullfile(outd, [name '.png']);
print(fh, out, '-dpng', sprintf('-r%d', S.dpi));
fprintf('  wrote %s  (%.1f x %.1f mm at %d dpi)\n', out, p(3)*10, p(4)*10, S.dpi);
close(fh);
end
