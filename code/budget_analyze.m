function budget_analyze(stage)
%BUDGET_ANALYZE  The three route comparison of Section 8.3, in two phases.
%
%   The verification calls the cheap routes owe are independent, so they run
%   in parallel workers like the collection did:
%
%   budget_analyze('emit')    rank with the proxy, train the surrogates, and
%                             write out every design that needs verifying
%   budget_analyze('report')  read the verifications and assemble Table 8
%
%   THREE DECLARED CAPS, because compute is finite and a stated bound is
%   honest where a silent truncation is not:
%     each cheap route verifies at most VER_CAP nominees;
%     the surrogate trains on at most the library that exists;
%     the direct route reports at most the calls its trace contains.
%   Table entries that a cap constrains are printed as lower bounds.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
jobs = fullfile(here, 'jobs');
af = fullfile(jobs, 'analyze.mat');

VER_CAP = 3;
budgets = [6, 9, 12];
nTrList = [5, 8];

switch stage
case 'emit'
    ctx = coarse_ctx();
    Lh = load(fullfile(here, 'results', 'res_lhs.mat'));
    X = Lh.X; Y = Lh.Y;

    % ---- the proxy ranks for free ---------------------------------------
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
    fprintf('proxy nominees (start time is outside its physics, set to 0):\n');
    disp(proxyList);

    % ---- the surrogates -------------------------------------------------
    surrList = cell(numel(nTrList), 1);
    for t = 1:numel(nTrList)
        nTr = nTrList(t);
        net = mlp_train(X(1:nTr,:), Y(1:nTr));
        mu0 = mlp_predict(net, X(1:nTr,:));
        fprintf('surrogate on %d points: in sample rms %.4f MUSD\n', ...
                nTr, sqrt(mean((mu0 - Y(1:nTr)).^2))/1e6);
        [g1, g2, g3] = ndgrid(linspace(ctx.lb(1), ctx.ub(1), 40), ...
                              linspace(ctx.lb(2), ctx.ub(2), 20), ...
                              linspace(ctx.lb(3), ctx.ub(3), 20));
        G = [g1(:), g2(:), g3(:)];
        mu = mlp_predict(net, G);
        surrList{t} = spreadPick(G, mu, 2, ctx);
        fprintf('surrogate %d nominees:\n', nTr); disp(surrList{t});
    end

    U = [proxyList; vertcat(surrList{:})];
    owner = [repmat("proxy", size(proxyList,1), 1)];
    for t = 1:numel(nTrList)
        owner = [owner; repmat("surr" + nTrList(t), size(surrList{t},1), 1)]; %#ok<AGROW>
    end
    tag = 'verify';
    save(fullfile(jobs, 'a1_in.mat'), '-v7', 'U', 'tag');
    save(af, '-v7', 'U', 'owner', 'proxyList', 'surrList', 'nTrList', ...
         'budgets', 'VER_CAP', 'X', 'Y');
    fid = fopen(fullfile(jobs, 'NEXT'), 'w');
    fprintf(fid, '%s %d', 'a1', size(U,1));
    fclose(fid);
    fprintf('\n%d designs to verify on %d workers\n', size(U,1), size(U,1));

case 'report'
    A = load(af);
    D = load(fullfile(here, 'results', 'res_direct.mat'));
    n = size(A.U, 1);
    J = nan(n, 1);
    d = dir(fullfile(jobs, 'a1_out*.mat'));
    for i = 1:numel(d)
        S = load(fullfile(d(i).folder, d(i).name));
        J(S.idx) = S.J(S.idx);
    end
    % A verification may fail to converge rather than merely be slow. The
    % honest handling is to name it and carry on with what did verify: a
    % route is then scored on its remaining nominees, and the table says
    % so. Silently dropping it, or waiting forever, would both be worse.
    miss = find(isnan(J));
    for m = miss(:)'
        fprintf(['NOT VERIFIED: %s nominee slug %.3f c %.3f start %.3f, ' ...
                 'the simulator did not converge on it\n'], A.owner(m), A.U(m,:));
    end
    assert(numel(miss) < numel(J), 'budget_analyze: nothing verified at all');

    isP = A.owner == "proxy";
    Jp = J(isP);
    Js = cell(numel(A.nTrList), 1);
    for t = 1:numel(A.nTrList)
        Js{t} = J(A.owner == "surr" + A.nTrList(t));
    end

    tr = D.trace;
    B = A.budgets;
    Jdir = nan(size(B)); Jpx = nan(size(B)); Jsu = nan(size(B));
    capD = false(size(B)); capP = false(size(B)); capS = false(size(B));
    for i = 1:numel(B)
        b = min(B(i), numel(tr));
        Jdir(i) = tr(b).best;  capD(i) = B(i) > numel(tr);

        kP = min(B(i), A.VER_CAP);
        Jpx(i) = max(Jp(1:kP), [], 'omitnan'); capP(i) = B(i) > A.VER_CAP;

        if B(i) <= 9, t = 1; else, t = 2; end
        nTr = A.nTrList(t);
        kS = max(min(B(i) - nTr, numel(Js{t})), 1);
        Jsu(i) = max(Js{t}(1:kS), [], 'omitnan');
        capS(i) = (B(i) - nTr) > numel(Js{t});
    end

    R = struct('budgets', B, 'Jdirect', Jdir, 'Jproxy', Jpx, 'Jsurr', Jsu, ...
               'capD', capD, 'capP', capP, 'capS', capS, 'VER_CAP', A.VER_CAP, ...
               'nTrList', A.nTrList, 'U', A.U, 'Jver', J, 'owner', A.owner, ...
               'uDirect', D.best.u, 'Jdirect_best', D.best.J, ...
               'nDirectCalls', numel(tr), 'nUnverified', numel(miss), ...
               'X', A.X, 'Y', A.Y);
    save(fullfile(here, 'results', 'res_budget.mat'), '-v7', 'R');

    fprintf('\n=== TABLE 8, BEST VERIFIED OBJECTIVE BY ROUTE, MUSD ===\n');
    fprintf('%6s %13s %13s %13s\n', 'B', 'direct', 'proxy', 'surrogate');
    for i = 1:numel(B)
        fprintf('%6d %12.4f%s %12.4f%s %12.4f%s\n', B(i), ...
                Jdir(i)/1e6, mark(capD(i)), Jpx(i)/1e6, mark(capP(i)), ...
                Jsu(i)/1e6, mark(capS(i)));
    end
    fprintf('* lower bound, the route hit a declared cap\n');
    fprintf('\ngaps against the direct route:\n');
    for i = 1:numel(B)
        fprintf('  B %2d: proxy %+.2f%%, surrogate %+.2f%%\n', B(i), ...
                100*(Jpx(i)-Jdir(i))/abs(Jdir(i)), ...
                100*(Jsu(i)-Jdir(i))/abs(Jdir(i)));
    end
    fprintf('\ndirect route best overall: %.4f MUSD at slug %.3f c %.3f start %.3f\n', ...
            D.best.J/1e6, D.best.u);
    fprintf('Saved: results/res_budget.mat\n');
end
end

% ==========================================================================
function L = spreadPick(C, s, k, ctx)
[~, ix] = sort(s, 'descend');
L = [];
for a = 1:numel(ix)
    u = C(ix(a), :);
    if ~isempty(L)
        if min(vecnorm((L - u) ./ (ctx.ub - ctx.lb), 2, 2)) < 0.15, continue; end
    end
    L = [L; u]; %#ok<AGROW>
    if size(L,1) >= k, break; end
end
end

function s = mark(c)
if c, s = '*'; else, s = ' '; end
end
