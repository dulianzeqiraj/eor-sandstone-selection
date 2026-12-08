function spe10_analyze()
%SPE10_ANALYZE  Random sample against pattern search on the SPE10 sector.
%
%   Reads res_spe10_lhs.mat and res_spe10_direct.mat and prints:
%
%   1. The best of the 10 sampled designs and the best design of the search
%      after 6, 10, 13 and 20 calls (Table 9 of the paper).
%   2. The calls at which the search improved its best design, and the
%      design variable changed by each. An improvement is strict: a call
%      that returns the value of the current best design is a repeat and is
%      not counted. The first release of this script counted such ties as
%      improvements, which a reviewer of the paper pointed out.
%
%   Saves res_spe10.mat.

here = fileparts(mfilename('fullpath'));
cd(here);

fLHS = fullfile(here, 'results', 'res_spe10_lhs.mat');
fDIR = fullfile(here, 'results', 'res_spe10_direct.mat');
assert(exist(fLHS, 'file') == 2 && exist(fDIR, 'file') == 2, ...
       'spe10_analyze: run run_spe10_budget first');
LH = load(fLHS);
D  = load(fDIR);
J = [D.trace.J]';
U = reshape([D.trace.u], 3, [])';

fprintf('=== SPE10 SECTOR: RANDOM SAMPLE AND PATTERN SEARCH ===\n');
fprintf('sample best    : %.4f MUSD (design %s)\n', ...
        max(LH.Y)/1e6, mat2str(LH.X(LH.Y == max(LH.Y), :), 4));
fprintf('search best    : %.4f MUSD at %s after %d calls\n', ...
        D.best.J/1e6, mat2str(D.best.u, 4), numel(D.trace));

calls = [6, 10, 13, numel(D.trace)];
fprintf('\nbest design of the search after B calls:\n');
searchBest = nan(size(calls));
for i = 1:numel(calls)
    searchBest(i) = max(J(1:calls(i)));
    fprintf('  B %2d : %.4f MUSD, %+.2f%% against the sample best\n', calls(i), ...
            searchBest(i)/1e6, 100*(searchBest(i) - max(LH.Y))/max(LH.Y));
end

% calls that improved the best design, strictly, and the variable changed
names = {'slug', 'concentration', 'start'};
best = -Inf; ub = [];
moves = struct('call', {}, 'variable', {});
for k = 1:numel(J)
    if J(k) > best
        if ~isempty(ub)
            ch = find(abs(U(k,:) - ub) > 1e-12);
            for c = ch, moves(end+1) = struct('call', k, 'variable', names{c}); end %#ok<AGROW>
        end
        best = J(k); ub = U(k,:);
    end
end
fprintf('\ncalls that improved the best design:\n');
for i = 1:numel(moves)
    fprintf('  call %2d through %s\n', moves(i).call, moves(i).variable);
end
first = nan(1, 3);
for d = 1:3
    i = find(strcmp({moves.variable}, names{d}), 1);
    if isempty(i)
        fprintf('  %-14s never improved the best design\n', names{d});
    else
        first(d) = moves(i).call;
    end
end
fprintf('distinct values among the %d calls: %d\n', numel(J), numel(unique(J)));

R = struct();
R.X = LH.X; R.Y = LH.Y;
R.trace = D.trace; R.best = D.best;
R.sampleBest = max(LH.Y);
R.calls = calls;
R.searchBest = searchBest;
R.sampleAboveSearch = max(LH.Y) > D.best.J;
R.moves = moves;
R.firstImprovement = first;
R.nDistinctValues = numel(unique(J));
save(fullfile(here, 'results', 'res_spe10.mat'), '-v7', 'R');
fprintf('\nSaved: results/res_spe10.mat\n');
end
