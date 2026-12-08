function fig4_recovery()
%FIG4_RECOVERY  Recovery and water cut over time (Fig. 4 of the paper).
%
%   Reference waterflood, low-salinity waterflooding, and polymer in
%   low-salinity water on the base realization, from the rate histories
%   stored in res_lowsal.mat and res_combo.mat.


S = fig_style();
here = fileparts(fileparts(fileparts(mfilename('fullpath'))));
R = @(f) load(fullfile(here, 'results', f));
day = 86400;

L = R('res_lowsal.mat'); L = L.R;
C = R('res_combo.mat');  C = C.R;
OOIP = L.OOIP;

t = cumsum(L.dt) / day / 365.25;
cases = { 'waterflood baseline',        L.qoNull, L.qwNull, S.col(1,:); ...
          'low-salinity',               L.qoLS,   L.qwLS,   S.col(3,:); ...
          'polymer in low salinity',    C.qo,     C.qw,     S.col(4,:) };

fh = fig_start(S.wFull, 82);

ax1 = subplot(2,1,1); hold(ax1, 'on');
for k = 1:size(cases,1)
    rf = 100 * cumsum(cases{k,2} .* L.dt) / OOIP;
    plot(t, rf, '-', 'Color', cases{k,4}, 'LineWidth', S.lw, ...
         'DisplayName', cases{k,1});
end
ylabel('Recovery (% of OOIP)');
legend('Location', 'northwest');
xlim([0 max(t)]); grid on; set(ax1, 'GridAlpha', 0.08);
set(ax1, 'XTickLabel', []);

ax2 = subplot(2,1,2); hold(ax2, 'on');
for k = 1:size(cases,1)
    wct = cases{k,3} ./ max(cases{k,3} + cases{k,2}, eps);
    plot(t, wct, '-', 'Color', cases{k,4}, 'LineWidth', S.lw, ...
         'HandleVisibility', 'off');
end
xlabel('Time (years)');
ylabel('Water Cut');
xlim([0 max(t)]); ylim([0 1]); grid on; set(ax2, 'GridAlpha', 0.08);

set(ax1, 'Position', [0.075 0.575 0.905 0.395]);
set(ax2, 'Position', [0.075 0.150 0.905 0.375]);
fig_finish(fh, 'fig4_recovery');
end
