function S = fig_style()
%FIG_STYLE  One place for the look of every figure in the article.
%
%   Sized and lettered for SPE Journal. The style guide asks for artwork at
%   one of two widths, a single column of 3.33 in or the full page of
%   6.83 in, at 300 dpi or better, with 8 point Arial or Helvetica bold for
%   axis titles and 8 point Arial or Helvetica for everything else inside
%   the figure. Those are the numbers below, so nothing is scaled on the way
%   to the page and 8 point in the script reaches the reader as 8 point.

S.font    = 'Helvetica';
S.fs      = 8;        % body copy inside the figure, SPE rule
S.fsLab   = 8;        % axis titles, drawn bold by fig_finish
S.fsSmall = 7;        % the one concession: dense diagram annotation
S.lw      = 1.2;      % data lines
S.lwAx    = 0.6;      % axes
S.wCol    = 25.4 * 3.33;   % mm, SPE single column
S.wFull   = 25.4 * 6.83;   % mm, SPE full page width
S.width   = S.wFull;       % default for the diagrams
S.dpi     = 600;

% colours chosen to stay distinguishable when printed grey: they differ in
% lightness as well as in hue
S.col = [ 0.11 0.31 0.55;      % deep blue, the baseline
          0.83 0.37 0.09;      % orange, polymer
          0.20 0.58 0.35;      % green, low salinity
          0.55 0.20 0.55;      % purple, the combination
          0.35 0.35 0.35 ];    % grey, references and nulls
S.grey  = [0.45 0.45 0.45];
S.faint = [0.85 0.85 0.85];

% A tint of a colour, light enough that dark text on it stays legible.
% rectangle() ignores a fourth alpha element in FaceColor on the print
% path, which is what made the Figure 1 boxes come out fully saturated
% with unreadable text, so the tint is computed rather than asked for.
S.tint = @(c, f) 1 - f * (1 - c);
end
