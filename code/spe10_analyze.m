function spe10_analyze()
%SPE10_ANALYZE  The stress verdict on the two replayed findings.
%
%   Reads res_spe10_lhs.mat and res_spe10_direct.mat and answers, in print:
%
%   1. Does the flat ridge survive? The Egg verdict was that the ten design
%      library contained a better design than the search found. Here the
%      same comparison is printed for the sector, with the budget curve of
%      the search read off its trace at 6, 9, 12 and 20 calls.
%   2. Does the search still leave the start time to last? The trace shows
%      when each coordinate first moved the incumbent.
%
%   Prints and saves res_spe10.mat; never writes into the manuscript. The
%   numbers enter the text only through claims registered in the verifiers.

here = fileparts(mfilename('fullpath'));
cd(here);

fLHS = fullfile(here, 'results', 'res_spe10_lhs.mat');
fDIR = fullfile(here, 'results', 'res_spe10_direct.mat');
assert(exist(fLHS, 'file') == 2 && exist(fDIR, 'file') == 2, ...
       'spe10_analyze: run run_spe10_budget first');
LH = load(fLHS);
D  = load(fDIR);

fprintf('=== SPE10 SECTOR: THE STRESS VERDICT ===\n');
fprintf('library best   : %.4f MUSD (design %s)\n', ...
        max(LH.Y)/1e6, mat2str(LH.X(LH.Y == max(LH.Y), :), 4));
fprintf('search best    : %.4f MUSD at %s after %d calls\n', ...
        D.best.J/1e6, mat2str(D.best.u, 4), numel(D.trace));

budgets = [6, 9, 12, numel(D.trace)];
fprintf('\nbudget curve of the search (incumbent at B calls):\n');
for b = budgets
    if b <= numel(D.trace)
        fprintf('  B %2d : %.4f MUSD\n', b, D.trace(b).best/1e6);
    end
end

flat = max(LH.Y) > D.best.J;
if flat
    fprintf('\nFLAT RIDGE SURVIVES: the unoptimized library beats the search here too\n');
else
    fprintf('\nFLAT RIDGE DOES NOT SURVIVE: the search beats the library on this geology\n');
end

% when did each coordinate first move the incumbent
u0 = D.trace(1).u;
moved = nan(1, 3);
for k = 2:numel(D.trace)
    if D.trace(k).J >= D.trace(k).best   % this call set the incumbent
        d = find(abs(D.trace(k).u - u0) > 1e-12, 1);
        if ~isempty(d) && isnan(moved(d)), moved(d) = k; end
        u0 = D.trace(k).u;
    end
end
names = {'slug', 'concentration', 'start time'};
fprintf('\nfirst call at which each coordinate moved the incumbent:\n');
for d = 1:3
    if isnan(moved(d))
        fprintf('  %-14s never\n', names{d});
    else
        fprintf('  %-14s call %d\n', names{d}, moved(d));
    end
end

R = struct();
R.X = LH.X; R.Y = LH.Y;
R.trace = D.trace; R.best = D.best;
R.libraryBest = max(LH.Y);
R.flatRidgeSurvives = flat;
R.firstMove = moved;
save(fullfile(here, 'results', 'res_spe10.mat'), '-v7', 'R');
fprintf('\nSaved: results/res_spe10.mat\n');
end
