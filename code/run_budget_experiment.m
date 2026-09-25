function run_budget_experiment()
%RUN_BUDGET_EXPERIMENT  The three route comparison of Section 8.3.
%
%   Reads the collected calls, assembles the three routes at each reported
%   budget, buys the verification calls the cheap routes still owe, and
%   writes Table 8. The accounting rule is the one registered before the
%   runs: a route may spend its budget however it likes, but every number
%   it reports must be a simulator output, so a route that searches on
%   something cheaper must pay for verification out of the same budget.
%
%     direct     all B calls to the compass search against the simulator
%     proxy      the Buckley Leverett proxy searches for free, then spends
%                its calls verifying its ranked nominees; it is blind to
%                the start time coordinate and nominates secondary mode
%     surrogate  B_tr calls buy a training set, the network is optimized at
%                no simulator cost, the rest verify its ranked nominees
%
%   TWO DECLARED CAPS, because compute is finite and silent truncation is
%   worse than a stated bound:
%     the proxy route verifies at most VER_CAP nominees, so its entry at a
%     budget above VER_CAP is a LOWER BOUND on what that route could reach;
%     the surrogate route trains on at most the LHS library that exists and
%     verifies at most VER_CAP nominees, with the same consequence.
%   Both caps are printed with the table and stated in the paper.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

VER_CAP = 4;
budgets = [8, 12, 16, 20];

D  = load(fullfile(here, 'results', 'res_direct.mat'));
Lh = load(fullfile(here, 'results', 'res_lhs.mat'));
X = Lh.X; Y = Lh.Y;
nLib = size(X, 1);
ctx = coarse_ctx();
progress_write('eksperimenti i buxhetit', 5, 'rruga direkte nga gjurma');

% ---- direct route: the incumbent read off one trace ----------------------
tr = D.trace;
Jdirect = nan(size(budgets));
for i = 1:numel(budgets)
    b = min(budgets(i), numel(tr));
    Jdirect(i) = tr(b).best;
end
fprintf('direct trace: %d calls available, best %.4f MUSD\n', numel(tr), D.best.J/1e6);

% ---- proxy route: rank for free, then verify -----------------------------
Pp = load(fullfile(here, 'results', 'res_proxy_setup.mat')); pxy = Pp.pxy;
slugs = linspace(ctx.lb(1), ctx.ub(1), 24);
concs = linspace(ctx.lb(2), ctx.ub(2), 8);
cand = []; score = [];
for a = 1:numel(slugs)
    for c = 1:numel(concs)
        d = struct('mode','polymer','slugPV',slugs(a),'cfrac',concs(c),'tD_end',2.41);
        o = bl_proxy(pxy, d);
        tt = o.tFrac * pxy.tHorizon; tt(1) = [];
        NpT = o.RFt * pxy.OOIP; NpT(1) = [];
        qo = max(diff([0; NpT]) ./ diff([0; tt]), 0);
        q  = pxy.Qtot_m3day/86400;
        mP = q * ctx.P.c_inj * concs(c) * (tt <= slugs(a)*pxy.PV/q);
        Jp = npv_from_rates(tt, qo, q*ones(size(tt)), q - qo, mP, ctx.E);
        cand = [cand; slugs(a), concs(c), 0]; %#ok<AGROW>
        score = [score; Jp];                  %#ok<AGROW>
    end
end
proxyList = spreadPick(cand, score, VER_CAP, ctx);
fprintf('\nproxy route: %d ranked nominees to verify (start time is blind, set to 0)\n', ...
        size(proxyList,1));
Jp_seq = nan(size(proxyList,1), 1);
for k = 1:size(proxyList,1)
    progress_write('eksperimenti i buxhetit', 10 + 25*k/VER_CAP, ...
                   sprintf('verifikim proxy %d', k));
    Jp_seq(k) = coarse_eval(proxyList(k,:), ctx, 'proxy');
end

% ---- surrogate route: two training sizes, ranked verification ------------
% the library affords at most nLib training points, so the distinct networks
% are the one a small budget can buy and the one the full library gives
nTrList = unique(min(max(budgets - VER_CAP, 4), nLib));
nets = struct('nTr', {}, 'list', {}, 'J', {});
for t = 1:numel(nTrList)
    nTr = nTrList(t);
    progress_write('eksperimenti i buxhetit', 40 + 25*t/numel(nTrList), ...
                   sprintf('trajnimi mbi %d pika', nTr));
    net = mlp_train(X(1:nTr,:), Y(1:nTr));
    [mu0, ~] = mlp_predict(net, X(1:nTr,:));
    fprintf('\nsurrogate on %d points: in sample rms %.4f MUSD\n', ...
            nTr, sqrt(mean((mu0 - Y(1:nTr)).^2))/1e6);
    [g1, g2, g3] = ndgrid(linspace(ctx.lb(1), ctx.ub(1), 40), ...
                          linspace(ctx.lb(2), ctx.ub(2), 20), ...
                          linspace(ctx.lb(3), ctx.ub(3), 20));
    G = [g1(:), g2(:), g3(:)];
    mu = mlp_predict(net, G);
    lst = spreadPick(G, mu, VER_CAP, ctx);
    Js = nan(size(lst,1), 1);
    for k = 1:size(lst,1)
        Js(k) = coarse_eval(lst(k,:), ctx, sprintf('surr_n%d', nTr));
    end
    nets(end+1) = struct('nTr', nTr, 'list', lst, 'J', Js); %#ok<AGROW>
end

% ---- assemble the table --------------------------------------------------
Jproxy = nan(size(budgets)); Jsurr = nan(size(budgets));
capProxy = false(size(budgets)); capSurr = false(size(budgets));
for i = 1:numel(budgets)
    B = budgets(i);
    kP = min(B, VER_CAP);
    Jproxy(i) = max(Jp_seq(1:kP));
    capProxy(i) = B > VER_CAP;

    nTr = min(max(B - VER_CAP, 4), nLib);
    t = find([nets.nTr] == nTr, 1);
    kS = min(B - nTr, VER_CAP);
    Jsurr(i) = max(nets(t).J(1:max(kS,1)));
    capSurr(i) = (B - nTr) > VER_CAP || (B - VER_CAP) > nLib;
end

R = struct('budgets', budgets, 'Jdirect', Jdirect, 'Jproxy', Jproxy, ...
           'Jsurr', Jsurr, 'capProxy', capProxy, 'capSurr', capSurr, ...
           'VER_CAP', VER_CAP, 'nLib', nLib, 'proxyList', proxyList, ...
           'Jp_seq', Jp_seq, 'nets', nets, 'uDirect', D.best.u, ...
           'Jdirect_best', D.best.J, 'X', X, 'Y', Y);
save(fullfile(here, 'results', 'res_budget.mat'), '-v7', 'R');

fprintf('\n=== TABLE 8, BEST VERIFIED OBJECTIVE BY ROUTE, MUSD ===\n');
fprintf('%6s %12s %12s %12s\n', 'B', 'direct', 'proxy', 'surrogate');
for i = 1:numel(budgets)
    fprintf('%6d %12.4f %12.4f%s %11.4f%s\n', budgets(i), Jdirect(i)/1e6, ...
            Jproxy(i)/1e6, tern(capProxy(i), '*', ' '), ...
            Jsurr(i)/1e6, tern(capSurr(i), '*', ' '));
end
fprintf('* lower bound: the route was capped at %d verification calls\n', VER_CAP);
fprintf('\ngaps against the direct route, positive means the cheap route wins:\n');
for i = 1:numel(budgets)
    fprintf('  B %2d: proxy %+.2f%%, surrogate %+.2f%%\n', budgets(i), ...
            100*(Jproxy(i)-Jdirect(i))/abs(Jdirect(i)), ...
            100*(Jsurr(i)-Jdirect(i))/abs(Jdirect(i)));
end
progress_write('eksperimenti i buxhetit', 100, 'Tabela 8 gati');
fprintf('Saved: results/res_budget.mat\n');
end

% ==========================================================================
function L = spreadPick(C, s, k, ctx)
% the top ranked designs, kept apart in the normalized box so a route does
% not spend its whole budget re verifying one hilltop
[~, ix] = sort(s, 'descend');
L = [];
for a = 1:numel(ix)
    u = C(ix(a), :);
    if ~isempty(L)
        dn = min(vecnorm((L - u) ./ (ctx.ub - ctx.lb), 2, 2));
        if dn < 0.15, continue; end
    end
    L = [L; u]; %#ok<AGROW>
    if size(L,1) >= k, break; end
end
end

function s = tern(c, a, b)
if c, s = a; else, s = b; end
end
