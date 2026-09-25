function run_polymer()
%RUN_POLYMER  Polymer flooding on the Egg baseline, with its negative control.
%
%   Two full resolution simulations, in this order:
%
%   1. The null test. The polymer model is run with zero polymer everywhere.
%      Swapping the model class must not move the answer, so the null Np is
%      compared against the canonical waterflood baseline of
%      results/res_baseline_opt.mat, and the run ABORTS if they disagree by
%      more than half a percent. No polymer claim is made over a model swap
%      that cannot reproduce its own baseline.
%
%   2. The polymer case. A slug of half a pore volume at the declared
%      concentration, injected from the start of the schedule, then chase
%      water to the same horizon, at the same total injection rate and the
%      same wells as the baseline. Secondary mode by design for this first
%      run; timing enters the design space in the optimization stage.
%
%   The polymer description comes from polymer_description.m, the single
%   declared source. Outputs go to results/res_polymer.mat, and every number
%   printed here is computed from the simulations of this run.

here = fileparts(mfilename('fullpath'));
cd(here);

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat ad-eor
mrstVerbose('off');
addpath(genpath(fullfile(here, 'src')));

tc = TestCase('egg_wo');
model0 = tc.model;
G = model0.G; rock = model0.rock;
state0 = tc.state0;
schedF = tc.schedule;
W0 = schedF.control(1).W;
isProd = [W0.sign] < 0;
inj = find(~isProd);
day = 86400;
Qtot = sum([W0(inj).val]);
pv = model0.operators.pv;
PV = sum(pv);
OOIP = sum(pv .* (1 - state0.s(:,1)));

[fp, P] = polymer_description(model0.fluid);
model = OilWaterPolymerModel(G, rock, fp);

state0p = state0;
state0p.cp    = zeros(G.cells.num, 1);
state0p.cpmax = zeros(G.cells.num, 1);

base = load(fullfile(here, 'results', 'res_baseline_opt.mat'));
NpBase = base.R.NpRefFull;

fprintf('=== POLYMER ON THE EGG BASELINE ===\n');
fprintf('declared description: c_inj %.3g kg/m3, viscosity multiplier %.3g,\n', ...
        P.c_inj, P.muMult);
fprintf('adsorption max %.3g kg/kg, dps %.3g, rrf %.3g, mixing %.3g\n', ...
        P.adsMax, P.dps, P.rrf, P.mixPar);

% ---- 1. null test --------------------------------------------------------
t0 = tic;
Wnull = W0;
for i = 1:numel(Wnull), Wnull(i).cp = 0; end
sched0 = schedF;
for c = 1:numel(sched0.control), sched0.control(c).W = Wnull; end
% relaxation dampens the Newton updates around the polymer front, which the
% smoke test showed is where the plain solver cuts its steps
nls = NonLinearSolver('useRelaxation', true);

fprintf('\n[null test] polymer model, zero polymer, full schedule\n');
wsN = simulateScheduleAD(state0p, model, sched0, 'NonLinearSolver', nls);
NpNull = prodOil(wsN, sched0, isProd);
relNull = abs(NpNull - NpBase) / NpBase;
fprintf('null Np %.6g m3 against baseline %.6g m3, difference %.3g%%  (%.1f min)\n', ...
        NpNull, NpBase, 100*relNull, toc(t0)/60);
assert(relNull < 0.005, ...
    'run_polymer: the model swap moved the baseline by %.3g%%, no polymer claim over this', ...
    100*relNull);
fprintf('null test PASSED: the model swap does not move the answer\n');

% ---- 2. the polymer slug case -------------------------------------------
slugPV = 0.5;                                  % slug size, pore volumes [design]
tSlug = slugPV * PV / Qtot;                    % seconds at the fixed total rate
cum = cumsum(schedF.step.val);
ctrl = 1 + (cum > tSlug);                      % 1 inside the slug, 2 in the chase

Wpoly = W0;
for i = 1:numel(Wpoly), Wpoly(i).cp = 0; end
for i = 1:numel(inj), Wpoly(inj(i)).cp = P.c_inj; end

schedP = struct();
schedP.control(1) = struct('W', Wpoly);
schedP.control(2) = struct('W', Wnull);
schedP.step.val = schedF.step.val;
schedP.step.control = ctrl;

fprintf('\n[polymer] slug %.2f PV (%.0f days) at %.3g kg/m3, then chase water\n', ...
        slugPV, tSlug/day, P.c_inj);
t1 = tic;
[wsP, statesP] = simulateScheduleAD(state0p, model, schedP, 'NonLinearSolver', nls);
NpPoly = prodOil(wsP, schedP, isProd);
fprintf('polymer Np %.6g m3  (%.1f min)\n', NpPoly, toc(t1)/60);

% Polymer accounting from first principles, because the OW polymer model
% routes wells through the generic facility and stores no per well polymer
% rate: injected mass is the injector water rate times its declared
% concentration for the control in force, produced mass is the water flux of
% each producer completion times the concentration of the cell it drains.
mInj = 0; mProd = 0;
for k = 1:numel(wsP)
    dtk = schedP.step.val(k);
    cpk = P.c_inj * (schedP.step.control(k) == 1);
    for i = inj(:)'
        mInj = mInj + max(wsP{k}(i).qWs, 0) * cpk * dtk;
    end
    for i = find(isProd)
        fl = wsP{k}(i).flux;
        if size(fl, 2) > 1, fl = fl(:, 1); end      % water column
        qwPerf = max(-fl, 0);                       % out of the reservoir
        mProd = mProd + sum(qwPerf .* statesP{k}.cp(W0(i).cells)) * dtk;
    end
end
sF = statesP{end};
mCell = sum(pv .* sF.s(:,1) .* sF.cp);
mAds  = sum(G.cells.volumes .* (1 - rock.poro) .* P.rhoRock .* fp.ads(sF.cp));
resid = (mInj - mProd - mCell - mAds) / max(mInj, eps);

dNp = NpPoly - NpNull;                 % increment against the SAME model class
utility = mInj / max(dNp, eps);        % kg polymer per incremental m3 oil

% watercut trajectories for the figure stage
[wctN, tN] = watercut(wsN, sched0, isProd);
[wctP, tP] = watercut(wsP, schedP, isProd);

R = struct();
R.P = P; R.slugPV = slugPV; R.tSlug_days = tSlug/day;
R.NpBase = NpBase; R.NpNull = NpNull; R.relNull = relNull;
R.NpPoly = NpPoly; R.dNp = dNp;
R.dRF = dNp / OOIP; R.RFpoly = NpPoly / OOIP; R.OOIP = OOIP;
R.mInj_kg = mInj; R.mProd_kg = mProd; R.mCell_kg = mCell; R.mAds_kg = mAds;
R.massResid = resid;
R.utility_kg_per_m3 = utility;
R.utility_kg_per_bbl = utility * 0.158987;
R.wctNull = wctN; R.tNull_days = tN/day;
R.wctPoly = wctP; R.tPoly_days = tP/day;
% full rate trajectories, so the economics never has to reconstruct them
[R.qoNull, R.qwNull, R.qwiNull] = rates(wsN, isProd);
[R.qoPoly, R.qwPoly_prod, R.qwiPoly] = rates(wsP, isProd);
R.walltime_min = toc(t0)/60;
save(fullfile(here, 'results', 'res_polymer.mat'), '-v7', 'R');

fprintf('\n=== POLYMER RESULT, FULL RESOLUTION, AGAINST THE NULL ===\n');
fprintf('incremental oil %.5g m3 (%.2f%% of OOIP)\n', dNp, 100*R.dRF);
fprintf('recovery factor %.4f against null %.4f\n', NpPoly/OOIP, NpNull/OOIP);
fprintf('polymer injected %.4g t, produced %.4g t, adsorbed %.4g t\n', ...
        mInj/1000, mProd/1000, mAds/1000);
fprintf('mass balance residual %.3g of injected\n', resid);
fprintf('utility %.3g kg polymer per incremental m3 (%.3g kg per bbl)\n', ...
        utility, R.utility_kg_per_bbl);
fprintf('total wall time %.1f min\n', R.walltime_min);
fprintf('Saved: results/res_polymer.mat\n');

% ======================================================================
    function Np = prodOil(ws, sched, isProd)
        Np = 0;
        for kk = 1:numel(ws)
            Np = Np - sum([ws{kk}(isProd).qOs]) * sched.step.val(kk);
        end
    end

    function [qo, qw, qwi] = rates(ws, isProd)
        n = numel(ws);
        qo = zeros(n,1); qw = zeros(n,1); qwi = zeros(n,1);
        for kk = 1:n
            qo(kk)  = -sum([ws{kk}(isProd).qOs]);
            qw(kk)  = -sum([ws{kk}(isProd).qWs]);
            qwi(kk) =  sum([ws{kk}(~isProd).qWs]);
        end
    end

    function [wct, t] = watercut(ws, sched, isProd)
        n = numel(ws);
        wct = zeros(n, 1); t = cumsum(sched.step.val);
        for kk = 1:n
            qo = -sum([ws{kk}(isProd).qOs]);
            qw = -sum([ws{kk}(isProd).qWs]);
            wct(kk) = qw / max(qw + qo, eps);
        end
    end
end
