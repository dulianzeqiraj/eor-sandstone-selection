function run_budget_data()
%RUN_BUDGET_DATA  Collect the simulator calls the budget experiment spends.
%
%   Two collections, in one job so the two never contend for the machine:
%
%   1. A space filling design of the three dimensional polymer design space,
%      the training set the learned surrogate route buys with its budget.
%      Latin hypercube, fixed seed, so the set is reproducible.
%
%   2. A direct route search: compass search from the centre of the box,
%      the derivative free local method of Section 7, run to the largest
%      budget the experiment reports. Because the incumbent is recorded at
%      every call, one run answers every smaller budget too, which is the
%      standard way to read a budget curve off a single optimizer trace.
%
%   Both write through coarse_eval, so every call lands in the shared
%   ledger with its route tag and its wall time.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

N_LHS = 10;      % the surrogate route's training purchase
B_MAX = 20;      % the direct route's largest reported budget

ctx = coarse_ctx();
if exist(ctx.ledger, 'file'), delete(ctx.ledger); end
progress_write('buxheti: te dhenat', 2, 'ndertimi i vleresuesit');
fprintf('=== BUDGET EXPERIMENT DATA COLLECTION ===\n');
fprintf('design space: slug [%.2f, %.2f] PV, c [%.3f, %.3f], start [%.2f, %.2f] PV\n', ...
        ctx.lb(1), ctx.ub(1), ctx.lb(2), ctx.ub(2), ctx.lb(3), ctx.ub(3));
fprintf('coarse schedule: %d steps over %.0f days\n', numel(ctx.dts), ctx.T/86400);

% ---- 1. the Latin hypercube training set ---------------------------------
fprintf('\n--- Latin hypercube, %d designs ---\n', N_LHS);
rng(42);
Xn = lhsdesign_local(N_LHS, 3);
X = ctx.lb + Xn .* (ctx.ub - ctx.lb);
Y = zeros(N_LHS, 1);
for i = 1:N_LHS
    progress_write('buxheti: LHS', 2 + 43*i/N_LHS, sprintf('dizajni %d nga %d', i, N_LHS));
    Y(i) = coarse_eval(X(i,:), ctx, 'lhs');
end
save(fullfile(here, 'results', 'res_lhs.mat'), '-v7', 'X', 'Y');
fprintf('LHS library saved: %d designs, best J %.4f MUSD\n', N_LHS, max(Y)/1e6);

% ---- 2. the direct route trace -------------------------------------------
fprintf('\n--- direct route, compass search to %d calls ---\n', B_MAX);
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
save(fullfile(here, 'results', 'res_direct.mat'), '-v7', 'trace', 'best');
fprintf('direct route done: %d calls, best J %.4f MUSD at slug %.3f c %.3f start %.3f\n', ...
        nCall, best.J/1e6, best.u(1), best.u(2), best.u(3));
progress_write('buxheti: te dhenat', 100, 'gati per analizen');

    function J = evalCount(u)
        J = coarse_eval(u, ctx, 'direct');
        nCall = nCall + 1;
        if isempty(trace), bj = J; else, bj = max(trace(end).best, J); end
        trace(end+1) = struct('u', u, 'J', J, 'best', bj); %#ok<AGROW>
        progress_write('buxheti: direkt', 45 + 53*nCall/B_MAX, ...
                       sprintf('thirrja %d nga %d', nCall, B_MAX));
    end
end

% ==========================================================================
function X = lhsdesign_local(n, d)
% Latin hypercube without the Statistics Toolbox: one stratified sample per
% interval per dimension, permuted independently.
X = zeros(n, d);
for j = 1:d
    p = randperm(n)';
    X(:, j) = (p - 1 + rand(n, 1)) / n;
end
end
