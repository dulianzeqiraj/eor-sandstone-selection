function probe_eval_determinism()
%PROBE_EVAL_DETERMINISM  Does the coarse evaluator reproduce, and under what.
%
%   The amortization rebuild re ran the ten library designs through the same
%   evaluator, the same context and the same code, and returned values up to
%   one percent away from the originals. coarse_eval documents itself as
%   deterministic, so one of two things is true and they have very different
%   consequences for Section 4.2 of the paper:
%
%     A. the evaluator is not deterministic at all, and every margin in
%        Table 8 smaller than a percent is noise;
%     B. it is deterministic within one execution configuration, and the
%        original serial run and the parallel rebuild simply took different
%        floating point paths through an adaptive solver.
%
%   The test that separates them: rerun ONE design SERIALLY, in a single
%   MATLAB with no pool, and compare with the original serial value from
%   res_lhs.mat. The design chosen is the one whose rebuild deviated most,
%   so the test is at its most sensitive. One call, about half an hour.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

LH = load(fullfile(here, 'results', 'res_lhs.mat'));
RB = load(fullfile(here, 'results', 'res_amortize_lib.mat')); RB = RB.R;
[~, worst] = max(RB.relDiff);
u = LH.X(worst, :);

fprintf('=== EVALUATOR DETERMINISM PROBE ===\n');
fprintf('design %d: slug %.4f, c %.4f, start %.4f\n', worst, u);
fprintf('original serial value  : %.6f MUSD\n', LH.Y(worst)/1e6);
fprintf('parallel rebuild value : %.6f MUSD  (relative %.3g)\n', ...
        RB.J(worst)/1e6, RB.relDiff(worst));
fprintf('computational threads available: %d\n', maxNumCompThreads);
p = gcp('nocreate');
if isempty(p)
    fprintf('parallel pool: none, this call is serial\n');
else
    fprintf('parallel pool: %d workers OPEN, delete it before trusting this probe\n', ...
            p.NumWorkers);
end

ctx = coarse_ctx();
J = coarse_eval(u, ctx, 'determinism-serial');

rel = abs(J - LH.Y(worst)) / abs(LH.Y(worst));
fprintf('\nserial rerun value     : %.6f MUSD\n', J/1e6);
fprintf('relative to the original serial value: %.3g\n', rel);
if rel < 1e-9
    fprintf('VERDICT B: deterministic serially; the rebuild differs because it ran parallel\n');
else
    fprintf('VERDICT A: not reproducible even serially, at the %.2g level\n', rel);
end

R = struct('u', u, 'J_original', LH.Y(worst), 'J_parallel', RB.J(worst), ...
           'J_serial', J, 'rel_serial', rel, ...
           'rel_parallel', RB.relDiff(worst), 'threads', maxNumCompThreads);
save(fullfile(here, 'results', 'res_determinism.mat'), '-v7', 'R');
fprintf('Saved: results/res_determinism.mat\n');
end
