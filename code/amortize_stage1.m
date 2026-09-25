function amortize_stage1()
%AMORTIZE_STAGE1  The amortization account, everything computable without a simulator.
%
%   The three re asked questions of amortization_design.md, answered for
%   every route that can answer them from stored data alone:
%
%     Q2  oil 70 -> 50 USD/bbl
%     Q3  produced water handling 1.50 -> 3.00 USD/bbl
%     Q4  slug upper bound 2.4 -> 1.2 PV, deck unchanged
%
%   The proxy route re ranks for free under any deck, because its score is
%   built from its own trajectories; this stage recomputes its full 24 by 8
%   candidate grid three times and reports its nominees. The library route
%   answers Q4 for free from the stored designs, and cannot answer Q2 or Q3
%   without trajectories it never stored. The direct route cannot answer any
%   of them without a new search. Every count printed here is a count of
%   simulator calls, the currency of Section 8.3.
%
%   No MRST model is built and nothing is simulated: this runs in seconds.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

% ---- the declared inputs, from their single sources ----------------------
E0 = economics_deck();
[~, P] = polymer_description(struct());
bbl = 0.158987;
lb = [0.4, 0.125, 0.0];
ub = [2.4, 1.000, 1.0];      % the box of coarse_ctx, restated
VER_CAP = 3;

PX = load(fullfile(here, 'results', 'res_proxy_setup.mat')); pxy = PX.pxy;
LH = load(fullfile(here, 'results', 'res_lhs.mat'));
DT = load(fullfile(here, 'results', 'res_direct.mat'));
Bd = load(fullfile(here, 'results', 'res_budget.mat'));      Bd = Bd.R;

% ---- the questions: Q1 as the baseline, then the three registered --------
Q = struct('name', {}, 'E', {}, 'ub', {}, 'deckMoved', {});
Q(1) = struct('name', 'Q1 the question already answered', ...
              'E', E0, 'ub', ub, 'deckMoved', false);
Q(2) = struct('name', 'Q2 oil 70 to 50 USD/bbl', ...
              'E', setfield(E0, 'oil_usd_m3', 50/bbl), 'ub', ub, ...
              'deckMoved', true);                                           %#ok<SFLD>
Q(3) = struct('name', 'Q3 produced water 1.50 to 3.00 USD/bbl', ...
              'E', setfield(E0, 'wprod_usd_m3', 3.00/bbl), 'ub', ub, ...
              'deckMoved', true);                                           %#ok<SFLD>
Q(4) = struct('name', 'Q4 slug bound 2.4 to 1.2 PV', ...
              'E', E0, 'ub', [1.2, ub(2), ub(3)], 'deckMoved', false);

% every design the package has already put through the coarse evaluator, so
% rule 1 of the registration can be applied instead of assumed
LEDX = ledgerDesigns(here);
fprintf('designs already evaluated by the coarse evaluator: %d\n', size(LEDX,1));

fprintf('=== AMORTIZATION, STAGE 1: what stored data can answer ===\n');
fprintf('deck as declared: oil %.1f USD/bbl, produced water %.2f USD/bbl\n\n', ...
        E0.oil_usd_m3*bbl, E0.wprod_usd_m3*bbl);

R = struct();
for q = 1:numel(Q)
    fprintf('--- %s ---\n', Q(q).name);
    Eq = Q(q).E; ubq = Q(q).ub;

    % ---- proxy route: free re rank over its own grid ---------------------
    [nom, sc] = proxyRank(pxy, P, Eq, lb, ubq);
    seen = arrayfun(@(k) alreadyEvaluated(nom(k,:), LEDX), 1:size(nom,1));
    if Q(q).deckMoved
        % a stored value was computed under the old deck, so being already
        % simulated does not answer the new question; only a stored
        % trajectory would, and the released ledger has none
        callsProxy = size(nom,1);
        note = 'stored calls do not carry over, the deck moved and no trajectory was kept';
    else
        callsProxy = sum(~seen);
        note = sprintf('%d of %d nominees already evaluated under this deck, so free', ...
                       sum(seen), numel(seen));
    end
    fprintf('proxy   : re ranks free; top nominee slug %.3f c %.3f, proxy score %.4f MUSD\n', ...
            nom(1,1), nom(1,2), sc(1)/1e6);
    fprintf('          %s\n', note);
    fprintf('          additional simulator calls %d\n', callsProxy);

    % ---- library route ---------------------------------------------------
    inBox = LH.X(:,1) <= ubq(1) + 1e-12;
    if ~Q(q).deckMoved
        % the deck is unchanged, so the stored values are still the values
        [bestJ, bi] = max(LH.Y(inBox));
        Xin = LH.X(inBox, :);
        fprintf('library : %d of %d designs survive the box; best survivor %.4f MUSD at slug %.3f\n', ...
                sum(inBox), numel(LH.Y), bestJ/1e6, Xin(bi,1));
        fprintf('          additional simulator calls 0 (stored values still answer the question)\n');
        fprintf('          the library loses %.4f MUSD against its own Q1 best by losing %d designs\n', ...
                (max(LH.Y) - bestJ)/1e6, numel(LH.Y) - sum(inBox));
        R.libQ4_best = bestJ; R.libQ4_nSurv = sum(inBox);
        R.libQ4_loss = max(LH.Y) - bestJ;
    else
        fprintf('library : cannot re score, the released ledger stored J but not the trajectory\n');
        fprintf('          additional simulator calls %d (rebuild the library to re score it)\n', ...
                numel(LH.Y));
    end

    % ---- direct route ----------------------------------------------------
    nDirect = numel(DT.trace);
    if q == 1
        fprintf('direct  : the search that was run, %d calls\n\n', nDirect);
    else
        fprintf('direct  : adaptive path, a new objective is a new search\n');
        fprintf('          additional simulator calls %d (its Q1 budget)\n\n', nDirect);
    end
end

% ---- the one number that summarises the account --------------------------
nDirect = numel(DT.trace);
fprintf('=== THE ASYMMETRY, per re asked question ===\n');
fprintf('proxy %d calls, library 0 or %d calls, direct %d calls\n', ...
        VER_CAP, numel(LH.Y), nDirect);
fprintf('ratio direct to proxy: %.2f\n', nDirect / VER_CAP);

R.VER_CAP = VER_CAP; R.nDirect = nDirect; R.nLib = numel(LH.Y);
R.ratio = nDirect / VER_CAP;
save(fullfile(here, 'results', 'res_amortize_stage1.mat'), '-v7', 'R');
fprintf('\nSaved: results/res_amortize_stage1.mat\n');
end

% ==========================================================================
function X = ledgerDesigns(here)
%LEDGERDESIGNS  Every design the coarse evaluator has already run, from all
%   ledgers of the Egg budget experiment.
X = [];
d = dir(fullfile(here, 'results', 'ledger_w*.mat'));
for i = 1:numel(d)
    S = load(fullfile(d(i).folder, d(i).name));
    f = fieldnames(S); Li = S.(f{1});
    X = [X; reshape([Li.u], 3, [])']; %#ok<AGROW>
end
L = load(fullfile(here, 'results', 'res_lhs.mat'));
X = [X; L.X];
D = load(fullfile(here, 'results', 'res_direct.mat'));
X = [X; reshape([D.trace.u], 3, [])'];
X = unique(round(X, 6), 'rows');
end

function tf = alreadyEvaluated(u, X)
%ALREADYEVALUATED  Is this design one the evaluator has already priced.
tf = any(all(abs(X - u) < 1e-6, 2));
end

function [nom, sc] = proxyRank(pxy, P, E, lb, ub)
%PROXYRANK  The proxy route's ranking, verbatim from run_budget_experiment,
%   with the deck and the box as arguments so a new question can be asked.
slugs = linspace(lb(1), ub(1), 24);
concs = linspace(lb(2), ub(2), 8);
cand = []; score = [];
for a = 1:numel(slugs)
    for c = 1:numel(concs)
        d = struct('mode','polymer','slugPV',slugs(a),'cfrac',concs(c),'tD_end',2.41);
        o = bl_proxy(pxy, d);
        tt = o.tFrac * pxy.tHorizon; tt(1) = [];
        NpT = o.RFt * pxy.OOIP; NpT(1) = [];
        qo = max(diff([0; NpT]) ./ diff([0; tt]), 0);
        q  = pxy.Qtot_m3day/86400;
        mP = q * P.c_inj * concs(c) * (tt <= slugs(a)*pxy.PV/q);
        Jp = npv_from_rates(tt, qo, q*ones(size(tt)), q - qo, mP, E);
        cand = [cand; slugs(a), concs(c), 0]; %#ok<AGROW>
        score = [score; Jp];                  %#ok<AGROW>
    end
end
[sc, ix] = sort(score, 'descend');
nom = cand(ix(1:3), :);
sc = sc(1:3);
end
