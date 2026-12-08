function run_spe10_budget(useParallel)
%RUN_SPE10_BUDGET  Random sample and pattern search on the SPE10 sector.
%
%   Repeats two of the search methods of the Egg experiment on the
%   spe10_ctx sector, with the same coarse_eval accounting: the sample of
%   ten Latin hypercube designs, with the seed and generator of the Egg
%   experiment, and a compass search from the centre of the design space,
%   capped at 20 calls. The search here is the sequential variant, which
%   accepts the first improving design in each coordinate direction; the
%   Egg search (budget_plan.m) evaluates a complete round and accepts the
%   best. Section 4.3 of the paper states this difference. The surrogate
%   and the proxy were not run on the sector; bl_proxy_setup() is written
%   for the Egg model.
%
%   Cost, scaled from the Egg coarse runs by cell count: on the order of
%   an hour per call, 10 + 20 calls, so near 30 hours serial; the Latin
%   hypercube stage parallelizes to seven workers, the search does not.
%   Run probe_spe10_wiring first.
%
%   Resume safe per stage: existing res_spe10_lhs.mat or
%   res_spe10_direct.mat are not recomputed.

if nargin < 1, useParallel = false; end
here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

N_LHS = 10;      % the Egg experiment's library size, kept identical
B_MAX = 20;      % the Egg experiment's largest direct budget, kept identical

ctx = spe10_ctx();
fprintf('=== SPE10 BUDGET REPLAY: %d cells, %d coarse steps ===\n', ...
        ctx.model0.G.cells.num, numel(ctx.dts));

% ---- stage 1: the Latin hypercube library ---------------------------------
fLHS = fullfile(here, 'results', 'res_spe10_lhs.mat');
if exist(fLHS, 'file')
    fprintf('stage 1 present, skipping\n');
else
    rng(42);                          % the Egg sample uses rng(42) too
    Xn = lhsdesign_local(N_LHS, 3);
    X = ctx.lb + Xn .* (ctx.ub - ctx.lb);
    Y = zeros(N_LHS, 1);
    if useParallel
        parfor i = 1:N_LHS
            Y(i) = coarse_eval(X(i,:), ctx, sprintf('spe10-lhs%d', i)); %#ok<PFBNS>
        end
    else
        for i = 1:N_LHS
            Y(i) = coarse_eval(X(i,:), ctx, 'spe10-lhs');
        end
    end
    save(fLHS, '-v7', 'X', 'Y');
    fprintf('LHS library saved: %d designs, best J %.4f MUSD\n', N_LHS, max(Y)/1e6);
end

% ---- stage 2: the compass search, sequential variant ----------------------
fDIR = fullfile(here, 'results', 'res_spe10_direct.mat');
if exist(fDIR, 'file')
    fprintf('stage 2 present, skipping\n');
else
    x = (ctx.lb + ctx.ub) / 2;
    step = (ctx.ub - ctx.lb) / 4;
    nCall = 0;
    trace = struct('u', {}, 'J', {}, 'best', {});
    Jx = evalCount(x);
    best = struct('u', x, 'J', Jx);
    while nCall < B_MAX
        improved = false;
        for d = 1:3
            for sgn = [1, -1]
                if nCall >= B_MAX, break; end
                xt = x; xt(d) = xt(d) + sgn * step(d);
                xt = min(max(xt, ctx.lb), ctx.ub);
                if all(abs(xt - x) < 1e-12), continue; end
                Jt = evalCount(xt);
                if Jt > Jx
                    x = xt; Jx = Jt; improved = true;
                    if Jt > best.J, best.u = xt; best.J = Jt; end
                    break
                end
            end
            if nCall >= B_MAX, break; end
        end
        if ~improved
            step = step / 2;
            if all(step < (ctx.ub - ctx.lb) / 64), break; end
        end
    end
    save(fDIR, '-v7', 'trace', 'best');
    fprintf('direct route done: %d calls, best J %.4f MUSD at slug %.3f c %.3f start %.3f\n', ...
            nCall, best.J/1e6, best.u(1), best.u(2), best.u(3));
end
fprintf('run_spe10_budget done; read the verdict with spe10_analyze\n');

    function J = evalCount(u)
        J = coarse_eval(u, ctx, 'spe10-direct');
        nCall = nCall + 1;
        if isempty(trace), bj = J; else, bj = max(trace(end).best, J); end
        trace(end+1) = struct('u', u, 'J', J, 'best', bj); %#ok<AGROW>
    end
end

% ==========================================================================
function X = lhsdesign_local(n, d)
% the generator of budget_plan.m, so rng(42) reproduces:
% one stratified sample per interval per dimension, permuted independently.
X = zeros(n, d);
for j = 1:d
    p = randperm(n)';
    X(:, j) = (p - 1 + rand(n, 1)) / n;
end
end
