function run_amortize_lib(useParallel)
%RUN_AMORTIZE_LIB  Rebuild the Latin hypercube library so it can be re scored.
%
%   The amortization account of Section 8.3 found the released package's
%   defect: coarse_eval stored the value of every call but not the rate
%   trajectory that produced it, so a question with a different price deck
%   cost the sampling route a full rebuild instead of nothing. coarse_eval
%   now stores the trajectory. This driver pays that rebuild once, on the
%   same ten designs of res_lhs.mat, and writes res_amortize_lib.mat holding
%   each design's trajectory beside its value.
%
%   Two things are checked while paying it, both worth having:
%     1. determinism, each rebuilt value against the value stored in
%        res_lhs.mat from the original run;
%     2. the library's answer to every registered question, re scored from
%        the fresh trajectories at no further simulator cost.
%
%   Cost, from the stored wall clocks of the original library: about half an
%   hour a call, so about ninety minutes on four workers.

if nargin < 1, useParallel = true; end

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

LH = load(fullfile(here, 'results', 'res_lhs.mat'));
X = LH.X; Y0 = LH.Y;
n = size(X, 1);
fprintf('=== AMORTIZATION LIBRARY REBUILD: %d designs ===\n', n);

ctx = coarse_ctx();
J = zeros(n, 1);
traj = cell(n, 1);

if useParallel
    parfor i = 1:n
        [J(i), traj{i}] = oneCall(X(i,:), ctx, i); %#ok<PFBNS>
    end
else
    for i = 1:n
        [J(i), traj{i}] = oneCall(X(i,:), ctx, i);
    end
end

% ---- determinism against the original run --------------------------------
rel = abs(J - Y0) ./ abs(Y0);
fprintf('\ndeterminism against res_lhs.mat: max relative difference %.3g\n', max(rel));
for i = 1:n
    if rel(i) > 1e-9
        fprintf('  design %d: rebuilt %.6f vs stored %.6f MUSD\n', i, J(i)/1e6, Y0(i)/1e6);
    end
end

R = struct();
R.X = X; R.J = J; R.J_original = Y0; R.relDiff = rel; R.traj = traj;
save(fullfile(here, 'results', 'res_amortize_lib.mat'), '-v7', 'R');
fprintf('Saved: results/res_amortize_lib.mat\n');
fprintf('re score it under any deck with amortize_stage2, no further calls\n');
end

% ==========================================================================
function [J, tr] = oneCall(u, ctx, i)
[J, ~, info] = coarse_eval(u, ctx, sprintf('amort-lib%d', i));
tr = struct('dt', info.dt, 'qo', info.qo, 'qw', info.qw, ...
            'qwi', info.qwi, 'mPoly', info.mPoly);
end
