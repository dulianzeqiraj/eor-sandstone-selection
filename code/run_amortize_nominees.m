function run_amortize_nominees(useParallel)
%RUN_AMORTIZE_NOMINEES  Verify the proxy route's answers to the deck questions.
%
%   The proxy route ranks for free under any deck, but Supplementary Section S-2 counts
%   only VERIFIED answers, and a verified value under a moved deck needs the
%   design's rate trajectory. This evaluates the union of the route's
%   nominee lists across the three questions of the repricing, with
%   trajectories stored, so that every one of them can be re scored under
%   any future deck at no further simulator cost.
%
%   The union is four designs, from results/amort_nominees.mat, computed by
%   the route's own spreadPick rule and reproducing its Q1 list exactly.
%   Four calls, so about half an hour on four workers.

if nargin < 1, useParallel = true; end

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

N = load(fullfile(here, 'results', 'amort_nominees.mat'));
U = N.U;
n = size(U, 1);
fprintf('=== AMORTIZATION NOMINEES: %d designs, trajectories stored ===\n', n);

ctx = coarse_ctx();
J = zeros(n, 1);
traj = cell(n, 1);

if useParallel
    parfor i = 1:n
        [J(i), traj{i}] = oneCall(U(i,:), ctx, i); %#ok<PFBNS>
    end
else
    for i = 1:n
        [J(i), traj{i}] = oneCall(U(i,:), ctx, i);
    end
end

R = struct();
R.U = U; R.J = J; R.traj = traj;
save(fullfile(here, 'results', 'res_amortize_nom.mat'), '-v7', 'R');
fprintf('\nSaved: results/res_amortize_nom.mat\n');
for i = 1:n
    fprintf('  slug %.4f c %.4f -> J %.4f MUSD under the declared deck\n', ...
            U(i,1), U(i,2), J(i)/1e6);
end
fprintf('re score under any deck with amortize_stage2, no further calls\n');
end

% ==========================================================================
function [J, tr] = oneCall(u, ctx, i)
[J, ~, info] = coarse_eval(u, ctx, sprintf('amort-nom%d', i));
tr = struct('dt', info.dt, 'qo', info.qo, 'qw', info.qw, ...
            'qwi', info.qwi, 'mPoly', info.mPoly);
end
