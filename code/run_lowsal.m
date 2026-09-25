function run_lowsal()
%RUN_LOWSAL  Low salinity waterflooding on the Egg baseline, verified.
%
%   Two full resolution simulations through the assembled model of
%   lowsal_build, in this order:
%
%   1. The null test. High salinity water injected into high salinity
%      connate: theta stays at one everywhere and forever, so the run must
%      reproduce the canonical waterflood baseline; it ABORTS beyond half a
%      percent, and no low salinity claim is built over a model swap that
%      cannot reproduce its own baseline.
%
%   2. The low salinity case. The declared dilution injected from the start
%      of the schedule at the same rates and wells, secondary mode. The
%      increment is measured against the null of the same model class, and
%      the economics prices the desalination premium on every injected
%      cubic meter, the method's only consumable.
%
%   Results, including full rate trajectories, go to results/res_lowsal.mat.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
progress_write('kripesia', 2, 'ndertimi');

[model, state0p, W0, isProd, inj, P, model0] = lowsal_build();
day = 86400; bbl = 0.158987;
schedF = struct();
tc = TestCase('egg_wo');
schedF = tc.schedule;
dt = schedF.step.val;
nT = numel(dt);
Qtot = sum([W0(inj).val]);
pv = model0.operators.pv;
OOIP = sum(pv .* (1 - state0p.s(:,1)));
E = economics_deck();

base = load(fullfile(here, 'results', 'res_baseline_opt.mat'));
NpBase = base.R.NpRefFull;
nls = NonLinearSolver('useRelaxation', true);

% ---- 1. null test: high salinity in, theta one forever -------------------
Wn = W0;
for i = 1:numel(Wn), Wn(i).cp = P.cHS; Wn(i).cs = 0; end
sched0 = schedF;
for c = 1:numel(sched0.control), sched0.control(c).W = Wn; end
fprintf('=== LOW SALINITY ON THE EGG BASELINE ===\n');
fprintf('declared: %g to %g kg/m3, dSor %.3f, water endpoint x%.2f\n', ...
        P.cHS, P.cLS, P.dSor, P.fwEnd);
fprintf('\n[null test] high salinity everywhere, full schedule\n');
t0 = tic;
afterFn = progress_afterstep('kripesia: nul-testi', nT, 5, 45);
wsN = simulateScheduleAD(state0p, model, sched0, ...
                         'NonLinearSolver', nls, 'afterStepFn', afterFn);
[qoN, qwN, qwiN] = rates(wsN, isProd);
NpNull = sum(qoN .* dt);
relNull = abs(NpNull - NpBase) / NpBase;
fprintf('null Np %.6g m3 against baseline %.6g m3, difference %.3g%%  (%.1f min)\n', ...
        NpNull, NpBase, 100*relNull, toc(t0)/60);
assert(relNull < 0.005, ...
    'run_lowsal: the model swap moved the baseline by %.3g%%, no claim over this', ...
    100*relNull);
fprintf('null test PASSED\n');

% ---- 2. the low salinity flood -------------------------------------------
Wl = W0;
for i = 1:numel(Wl), Wl(i).cp = P.cHS; Wl(i).cs = 0; end
for i = inj(:)', Wl(i).cp = P.cLS; end
schedL = schedF;
for c = 1:numel(schedL.control), schedL.control(c).W = Wl; end
fprintf('\n[low salinity] dilution %g to %g from the start, full schedule\n', ...
        P.cHS, P.cLS);
t1 = tic;
afterFn = progress_afterstep('kripesia: rasti LS', nT, 45, 95);
wsL = simulateScheduleAD(state0p, model, schedL, ...
                         'NonLinearSolver', nls, 'afterStepFn', afterFn);
[qoL, qwL, qwiL] = rates(wsL, isProd);
NpLS = sum(qoL .* dt);
fprintf('low salinity Np %.6g m3  (%.1f min)\n', NpLS, toc(t1)/60);

% ---- economics from measured rates ---------------------------------------
tEdge = cumsum(dt);
[npvNull, ~] = npv_from_rates(tEdge, qoN, qwiN, qwN, zeros(nT,1), E);
% the desalination premium prices every injected cubic meter of the LS case
Elow = E;
premium = E.lowsal_usd_m3;
[npvLSraw, parts] = npv_from_rates(tEdge, qoL, qwiL, qwL, zeros(nT,1), Elow);
yr = 365.25*day;
disc = exp(-E.disc_yr * (tEdge - dt/2) / yr);
costPrem = premium * sum(qwiL .* dt .* disc);
npvLS = npvLSraw - costPrem;

dNp = NpLS - NpNull;
R = struct();
R.P = P; R.E = E;
R.NpBase = NpBase; R.NpNull = NpNull; R.relNull = relNull;
R.NpLS = NpLS; R.dNp = dNp; R.dRF = dNp / OOIP;
R.RFnull = NpNull / OOIP; R.RFls = NpLS / OOIP; R.OOIP = OOIP;
R.npvNull = npvNull; R.npvLS = npvLS; R.dNPV = npvLS - npvNull;
R.premium_MUSD = costPrem / 1e6;
R.qoNull = qoN; R.qwNull = qwN; R.qwiNull = qwiN;
R.qoLS = qoL; R.qwLS = qwL; R.qwiLS = qwiL;
R.dt = dt;
R.walltime_min = toc(t0) / 60;
save(fullfile(here, 'results', 'res_lowsal.mat'), '-v7', 'R');

fprintf('\n=== LOW SALINITY RESULT, FULL RESOLUTION, AGAINST THE NULL ===\n');
fprintf('incremental oil %.5g m3 (%.2f%% of OOIP), RF %.4f against %.4f\n', ...
        dNp, 100*R.dRF, R.RFls, R.RFnull);
fprintf('NPV %.4g against %.4g MUSD: delta %+.4g MUSD (premium %.3g MUSD)\n', ...
        npvLS/1e6, npvNull/1e6, R.dNPV/1e6, R.premium_MUSD);
fprintf('cost per incremental barrel: %.3g USD/bbl\n', ...
        costPrem / max(dNp, eps) * bbl);
fprintf('total wall time %.1f min\n', R.walltime_min);
fprintf('Saved: results/res_lowsal.mat\n');
progress_write('perfunduar', 100, sprintf('dNPV %+.1f MUSD', R.dNPV/1e6));

    function [qo, qw, qwi] = rates(ws, isProd)
        n = numel(ws);
        qo = zeros(n,1); qw = zeros(n,1); qwi = zeros(n,1);
        for kk = 1:n
            qo(kk)  = -sum([ws{kk}(isProd).qOs]);
            qw(kk)  = -sum([ws{kk}(isProd).qWs]);
            qwi(kk) =  sum([ws{kk}(~isProd).qWs]);
        end
    end
end
