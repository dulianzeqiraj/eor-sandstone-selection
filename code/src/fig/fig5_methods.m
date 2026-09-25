function fig5_methods()
%FIG5_METHODS  The verified chemical family on one pair of axes.
%
%   Figure 5 answers the operator's question directly: what does each method
%   deliver, and what does it cost to deliver it. Incremental recovery runs
%   up the vertical axis and discounted value across the horizontal, so a
%   method that recovers more oil for less money sits toward the upper
%   right, and the frontier the polymer designs trace is visible as a
%   frontier rather than as a table.
%
%   Every point is read from the stored results of the verified runs; the
%   figure holds no number of its own.
%
%   Redrawn September 2026 at the SPE single column width. The legend was
%   the problem: it took a quarter of the panel, and its two polymer
%   entries carried the same colour and the same marker, so the reader
%   could not tell which point was which. The points are labelled where
%   they sit instead, which is what a five point scatter wants, and the
%   legend is gone.

S = fig_style();
here = fileparts(fileparts(fileparts(mfilename('fullpath'))));
R = @(f) load(fullfile(here, 'results', f));

P  = R('res_polymer.mat');  P = P.R;
VD = R('verified_designs.mat'); VD = VD.VD;
L  = R('res_lowsal.mat');   L = L.R;
C  = R('res_combo.mat');    C = C.R;
OOIP = P.OOIP;

fh = fig_start(S.wCol, 74);
ax = axes('Position', [0.175 0.155 0.795 0.815]); hold(ax, 'on');
xLo = -2; xHi = 44; yLo = -0.8; yHi = 15.2;

% the additive expectation, so the combination can be read against it
xa = VD(2).dNPV/1e6 + L.dNPV/1e6;
ya = 100*(VD(2).dNp + L.dNp)/OOIP;
plot(xa, ya, 'p', 'MarkerSize', 11, 'MarkerEdgeColor', S.grey, ...
     'MarkerFaceColor', 'none', 'LineWidth', 0.9);

% the polymer frontier as a line, the other methods as points
fx = [VD(1).dNPV, VD(2).dNPV]/1e6;
fy = 100*[VD(1).dNp, VD(2).dNp]/OOIP;
plot(fx, fy, '-', 'Color', S.tint(S.col(2,:), 0.45), 'LineWidth', 1);

pts = { VD(1).dNPV/1e6, 100*VD(1).dNp/OOIP, S.col(2,:), 'o', ...
        'polymer, 1.2 PV',        'right',  -1.1,  -0.55; ...
        VD(2).dNPV/1e6, 100*VD(2).dNp/OOIP, S.col(2,:), '^', ...
        'polymer, continuous',    'right',  -1.1,   0.75; ...
        L.dNPV/1e6,     100*L.dRF,          S.col(3,:), 's', ...
        'low salinity',           'left',    1.3,   0.10; ...
        C.dNPV/1e6,     100*C.dRF,          S.col(4,:), 'd', ...
        'combination',            'right',  -1.6,  -0.95 };

for k = 1:size(pts,1)
    plot(pts{k,1}, pts{k,2}, pts{k,4}, 'MarkerSize', 6, ...
         'MarkerFaceColor', pts{k,3}, 'MarkerEdgeColor', 'none');
    text(pts{k,1} + pts{k,7}, pts{k,2} + pts{k,8}, pts{k,5}, ...
         'HorizontalAlignment', pts{k,6}, 'VerticalAlignment', 'middle', ...
         'FontSize', S.fsSmall, 'Color', pts{k,3});
end

% the baseline sits at the origin by construction, and saying so is the point
plot(0, 0, '+', 'Color', S.col(1,:), 'MarkerSize', 8, 'LineWidth', 1.2);
text(1.3, 0.35, 'optimized waterflood', 'FontSize', S.fsSmall, ...
     'Color', S.col(1,:), 'VerticalAlignment', 'middle');

% the star and the diamond nearly coincide, which is the additivity result,
% so one leader serves both rather than two labels fighting for the space
text(xa - 1.0, ya + 1.55, 'sum of the two', 'HorizontalAlignment', 'right', ...
     'FontSize', S.fsSmall, 'Color', S.grey, 'VerticalAlignment', 'middle');
text(xa - 1.0, ya + 0.75, 'solo results', 'HorizontalAlignment', 'right', ...
     'FontSize', S.fsSmall, 'Color', S.grey, 'VerticalAlignment', 'middle');
line([xa - 0.9, xa - 0.15], [ya + 0.80, ya + 0.35], 'Color', S.faint, ...
     'LineWidth', 0.7);

xlabel('Incremental NPV (million USD)');
ylabel('Incremental Recovery (% of OOIP)');
xlim([xLo xHi]); ylim([yLo yHi]);
grid on; set(ax, 'GridAlpha', 0.08);

h = setdiff(findall(ax, 'Type', 'text'), ...
            [get(ax,'XLabel') get(ax,'YLabel') get(ax,'Title')]);
for k = 1:numel(h)
    e = get(h(k), 'Extent');
    if e(1) < xLo || e(1) + e(3) > xHi || e(2) < yLo || e(2) + e(4) > yHi
        fprintf('  WARNING fig5: label "%s" leaves the axes\n', get(h(k), 'String'));
    end
end

fig_finish(fh, 'fig5_methods');
end
