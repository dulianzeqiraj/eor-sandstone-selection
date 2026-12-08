function run_ensemble(reals, useParallel)
%RUN_ENSEMBLE  Low salinity and combination runs on the Egg ensemble members.
%
%   For each ensemble realization r, three full schedule simulations of the
%   generic low salinity model class, byte identical in construction to the
%   verified base runs through lowsal_build('combo', r):
%
%     null   saline water only, the realization's own reference
%     ls     twenty fold diluted injection, no polymer
%     combo  continuous polymer at the NPV optimal concentration in diluted
%            water, the manuscript's best verified design
%
%   Every increment is measured against the null of the same realization,
%   so the ranges show whether the order of the methods holds across
%   realizations, not how good each realization is. The polymer solo leg is
%   not run: it lives in
%   the legacy class, and rerunning the class swap per member would repeat a
%   comparison already bounded by the 0.096 percent difference between them.
%
%   Resume safe: a realization with an existing results/res_ens_r<k>.mat is
%   skipped, so the loop can be stopped and rerun. Cost, calibrated on the
%   stored base runs: about three simulations of 35 to 45 minutes per
%   realization, so near two hours serial per member.
%
%   run_ensemble()            realizations 1:10, serial
%   run_ensemble(1:20, true)  twenty members on a parpool

if nargin < 1 || isempty(reals), reals = 1:10; end
if nargin < 2, useParallel = false; end

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

todo = reals(arrayfun(@(r) ~exist(fullfile(here, 'results', ...
                      sprintf('res_ens_r%d.mat', r)), 'file'), reals));
fprintf('=== ENSEMBLE BANDS: %d of %d realizations to run ===\n', ...
        numel(todo), numel(reals));

if useParallel && ~isempty(todo)
    parfor i = 1:numel(todo)
        ens_one(todo(i), here); %#ok<PFBNS>
    end
else
    for i = 1:numel(todo)
        ens_one(todo(i), here);
    end
end
fprintf('run_ensemble done; collect with ensemble_analyze\n');
end

% ==========================================================================
function ens_one(r, here)
t0 = tic;
fprintf('\n[r%d] building\n', r);
[model, state0p, W0, isProd, inj, P, model0] = lowsal_build('combo', r);

tc = TestCase('egg_wo', 'realization', r);
sched = tc.schedule;
dt = sched.step.val;
pv = model0.operators.pv;
OOIP = sum(pv .* (1 - state0p.s(:, 1)));
E = economics_deck();
day = 86400; yr = 365.25*day;
nls = NonLinearSolver('useRelaxation', true);

    function [Np, npv, qo, qwi, qw] = leg(tag, cs_inj, cp_inj, withPrem)
        W = W0;
        for i = 1:numel(W), W(i).cp = 0; W(i).cs = P.cHS; end
        for i = inj(:)', W(i).cp = cp_inj; W(i).cs = cs_inj; end
        s = sched;
        for c = 1:numel(s.control), s.control(c).W = W; end
        ws = simulateScheduleAD(state0p, model, s, 'NonLinearSolver', nls);
        n = numel(ws);
        qo = zeros(n,1); qw = zeros(n,1); qwi = zeros(n,1);
        for k = 1:n
            qo(k)  = -sum([ws{k}(isProd).qOs]);
            qw(k)  = -sum([ws{k}(isProd).qWs]);
            qwi(k) =  sum([ws{k}(~isProd).qWs]);
        end
        Np = sum(qo .* dt);
        tEdge = cumsum(dt);
        mPoly = cp_inj * qwi;
        npv = npv_from_rates(tEdge, qo, qwi, qw, mPoly, E);
        if withPrem
            disc = exp(-E.disc_yr * (tEdge - dt/2) / yr);
            npv = npv - E.lowsal_usd_m3 * sum(qwi .* dt .* disc);
        end
        fprintf('[r%d] %-5s Np %.6g m3, NPV %.4f MUSD\n', r, tag, Np, npv/1e6);
    end

[NpN, npvN, ~, qwiN, qwN] = leg('null',  P.cHS, 0,           false);
[NpL, npvL, ~, qwiL, qwL] = leg('ls',    P.cLS, 0,           true);
[NpC, npvC, qo, qwi, qw]  = leg('combo', P.cLS, P.cinj_poly, true);

R = struct();
R.realization = r;
R.OOIP = OOIP;
R.NpNull = NpN;  R.npvNull = npvN;
R.NpLS   = NpL;  R.npvLS   = npvL;
R.NpC    = NpC;  R.npvC    = npvC;
R.dRF_LS    = (NpL - NpN) / OOIP;
R.dNPV_LS   = npvL - npvN;
R.dRF_combo = (NpC - NpN) / OOIP;
R.dNPV_combo = npvC - npvN;
R.poly_kg = P.cinj_poly * sum(qwi .* dt);
% water cycle scalars per leg [null, ls, combo], added 13 Aug 2026 after the
% base-vs-members dNPV gap traced to injected volume; members r1 to r4
% predate this field and carry only poly_kg
R.winj  = [sum(qwiN .* dt), sum(qwiL .* dt), sum(qwi .* dt)];
R.wprod = [sum(qwN  .* dt), sum(qwL  .* dt), sum(qw  .* dt)];
R.walltime_min = toc(t0) / 60;
save(fullfile(here, 'results', sprintf('res_ens_r%d.mat', r)), '-v7', 'R');
fprintf('[r%d] done in %.1f min: dRF_combo %.4f, dNPV_combo %+.2f MUSD\n', ...
        r, R.walltime_min, R.dRF_combo, R.dNPV_combo/1e6);
end
