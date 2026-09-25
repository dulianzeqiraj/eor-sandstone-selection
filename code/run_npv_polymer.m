function run_npv_polymer()
%RUN_NPV_POLYMER  Polymer design under the NPV objective, with live progress.
%
%   The economic closing of the loop: the declared price deck prices what
%   the method consumes, the proxy sweeps the design space under NPV in
%   seconds, and the interior optimum it nominates goes to one full
%   resolution verification whose measured rates give the only NPV the
%   article reports. Progress lands in results/progress.json after every
%   stage and every simulation step, for the live window.
%
%   Stages and their share of the progress bar:
%      0-  5   deck, paths, stored results
%      5- 12   economics of the ALREADY VERIFIED runs, from stored rates
%     12- 18   proxy NPV sweep, nominee selection
%     18- 97   full resolution verification of the nominee
%     97-100   accounting, saving

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
progress_write('nisje', 1, 'rruge dhe pako');

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat ad-eor linearsolvers
mrstVerbose('off');

E = economics_deck();
day = 86400; yr = 365.25*day; bbl = 0.158987;
fprintf('=== NPV OBJECTIVE, DECLARED DECK ===\n');
fprintf('oil %.0f USD/bbl, discount %.0f%%/yr, polymer %.2f USD/kg,\n', ...
        E.oil_usd_m3*bbl, 100*E.disc_yr, E.polymer_usd_kg);
fprintf('injection water %.2f USD/bbl, produced water %.2f USD/bbl\n', ...
        E.winj_usd_m3*bbl, E.wprod_usd_m3*bbl);
progress_write('pakoja ekonomike', 5, 'deck i deklaruar');

% ---- economics of what is already verified, from stored trajectories -----
S = load(fullfile(here, 'results', 'res_polymer.mat')); R0 = S.R;
tc = TestCase('egg_wo');
W0 = tc.schedule.control(1).W;
isProd = [W0.sign] < 0;
Qtot = sum([W0(~isProd).val]);
PV = R0.OOIP / (1 - 0.1);  %#ok<NASGU> % not used; kept out of any claim

% rates reconstructed from stored water cut, closure checked against the
% stored cumulative before any use
tN = R0.tNull_days(:) * day;
qoN = Qtot * (1 - R0.wctNull(:));
closN = abs(trapzcum(tN, qoN) - R0.NpNull) / R0.NpNull;
tP = R0.tPoly_days(:) * day;
qoP = Qtot * (1 - R0.wctPoly(:));
closP = abs(trapzcum(tP, qoP) - R0.NpPoly) / R0.NpPoly;
fprintf('\nclosure of reconstructed rates: null %.2f%%, polymer %.2f%%\n', ...
        100*closN, 100*closP);
% The null anchor must close, because the delta NPV of every method is
% measured against it. The polymer reconstruction is allowed to fail: during
% the slug the liquid production is not the injection rate, the wells are on
% BHP, so a watercut reconstruction is invalid there and its economics is
% simply not computed from storage. The nominee's NPV never depends on it,
% it comes from that run's own measured rates.
assert(closN < 0.03, ...
       'run_npv_polymer: the null anchor does not close, no economics over it');

mPolyN = zeros(size(tN));
[npvNull, ~]  = npv_from_rates(tN, qoN, Qtot*ones(size(tN)), Qtot - qoN, mPolyN, E);
fprintf('null NPV from stored rates (closure %.2f%%): %.4g MUSD\n', ...
        100*closN, npvNull/1e6);
if closP < 0.03
    slugT = R0.tSlug_days * day;
    mPolyP = R0.P.c_inj * Qtot * ((tP - diff([0; tP])/2) <= slugT);
    [npvPoly, pp] = npv_from_rates(tP, qoP, Qtot*ones(size(tP)), Qtot - qoP, mPolyP, E);
    fprintf('polymer 0.5 PV NPV %.4g MUSD, delta %+.4g MUSD (bill %.3g MUSD)\n', ...
            npvPoly/1e6, (npvPoly - npvNull)/1e6, pp.polymer/1e6);
else
    fprintf(['stored polymer economics NOT computable from watercut alone ' ...
             '(closure %.1f%%); rate trajectories are stored from now on\n'], 100*closP);
end
progress_write('ekonomia e vrapimeve te verifikuara', 12, ...
               sprintf('null NPV %.1f MUSD', npvNull/1e6));

% ---- proxy sweep under NPV ----------------------------------------------
% The box runs to continuous polymer on purpose: the first sweep's nominee
% sat on the 1.2 PV edge with the table still rising, so the box was too
% small, and a nominee on the edge of an extended box would say the optimum
% is continuous injection, which is a legitimate polymer flood design.
L = load(fullfile(here, 'results', 'res_proxy_setup.mat')); pxy = L.pxy;
slugs = 0.1:0.1:2.4;
concs = 0.125:0.125:1.0;
TH = pxy.tHorizon;
w0 = bl_proxy(pxy, struct('mode','water','slugPV',0,'cfrac',0,'tD_end',2.41));
NPVp = zeros(numel(slugs), numel(concs));
for a = 1:numel(slugs)
    for b = 1:numel(concs)
        d = struct('mode','polymer','slugPV',slugs(a),'cfrac',concs(b),'tD_end',2.41);
        o = bl_proxy(pxy, d);
        tt = o.tFrac * TH; tt(1) = [];
        NpT = o.RFt * pxy.OOIP; NpT(1) = [];
        qo = max(diff([0; NpT]) ./ diff([0; tt]), 0);
        mPoly = pxy.Qtot_m3day/day * 3.0 * concs(b) * (tt <= slugs(a)*pxy.PV/(pxy.Qtot_m3day/day)*day);
        NPVp(a,b) = npv_from_rates(tt, qo, pxy.Qtot_m3day/day*ones(size(tt)), ...
                                   pxy.Qtot_m3day/day - qo, mPoly, E);
    end
end
ow = bl_proxy(pxy, struct('mode','water','slugPV',0,'cfrac',0,'tD_end',2.41));
ttw = ow.tFrac * TH; ttw(1) = [];
NpW = ow.RFt * pxy.OOIP; NpW(1) = [];
qow = max(diff([0; NpW]) ./ diff([0; ttw]), 0);
NPVw = npv_from_rates(ttw, qow, pxy.Qtot_m3day/day*ones(size(ttw)), ...
                      pxy.Qtot_m3day/day - qow, zeros(size(ttw)), E);

dNPV = (NPVp - NPVw) / 1e6;
fprintf('\nproxy NPV sweep (MUSD over proxy waterflood), rows slug PV, cols c fraction:\n');
fprintf('%8s', 'slug'); fprintf('  c=%.2f', concs); fprintf('\n');
for a = 1:numel(slugs)
    fprintf('%8.1f', slugs(a)); fprintf('  %6.1f', dNPV(a,:)); fprintf('\n');
end
[~, ix] = max(NPVp(:)); [ia, ib] = ind2sub(size(NPVp), ix);
slugStar = slugs(ia); cStar = concs(ib);
fprintf('proxy nominee under NPV: slug %.1f PV at c fraction %.3f\n', slugStar, cStar);
progress_write('proxy nen NPV', 18, sprintf('nominimi %.1f PV, c %.3f', slugStar, cStar));

% if this exact design is already verified, reuse it instead of paying the
% simulation twice; the verified library accumulates across runs
vlib = fullfile(here, 'results', 'verified_designs.mat');
if exist(vlib, 'file')
    VL = load(vlib); VD = VL.VD;
    hit = find(abs([VD.slugPV] - slugStar) < 1e-9 & ...
               abs([VD.cfrac]  - cStar)   < 1e-9, 1);
    if ~isempty(hit)
        fprintf('nominee already verified on %s: dNPV %+.4g MUSD; reusing\n', ...
                VD(hit).stamp, VD(hit).dNPV/1e6);
        progress_write('perfunduar', 100, 'nominimi ishte i verifikuar');
        return
    end
end

% ---- one full resolution verification of the nominee ---------------------
[fp, P] = polymer_description(tc.model.fluid);
model = OilWaterPolymerModel(tc.model.G, tc.model.rock, fp);
state0p = tc.state0;
state0p.cp = zeros(tc.model.G.cells.num, 1);
state0p.cpmax = zeros(tc.model.G.cells.num, 1);
schedF = tc.schedule;
cinj = P.c_inj * cStar;
tSlug = slugStar * sum(tc.model.operators.pv) / Qtot;
cum = cumsum(schedF.step.val);
ctrl = 1 + (cum > tSlug);
Wp = W0; for i = 1:numel(Wp), Wp(i).cp = 0; end
for i = find(~isProd), Wp(i).cp = cinj; end
Wn = W0; for i = 1:numel(Wn), Wn(i).cp = 0; end
schedP = struct();
schedP.control(1) = struct('W', Wp);
schedP.control(2) = struct('W', Wn);
schedP.step.val = schedF.step.val;
schedP.step.control = ctrl;

nls = get_nls();
fprintf('\n[verifikim] slug %.1f PV me %.3g kg/m3, orari i plote 123 hapa\n', ...
        slugStar, cinj);
t1 = tic;
afterFn = progress_afterstep('verifikimi i nominimit', numel(schedP.step.val), 18, 97);
wsV = simulateScheduleAD(state0p, model, schedP, 'NonLinearSolver', nls, ...
                         'afterStepFn', afterFn);
tV = toc(t1);

dt = schedP.step.val;
n = numel(wsV);
qoV = zeros(n,1); qwV = zeros(n,1); qwiV = zeros(n,1);
for k = 1:n
    qoV(k)  = -sum([wsV{k}(isProd).qOs]);
    qwV(k)  = -sum([wsV{k}(isProd).qWs]);
    qwiV(k) =  sum([wsV{k}(~isProd).qWs]);
end
NpV = sum(qoV .* dt);
mPolyV = cinj * qwiV .* (schedP.step.control == 1);
[npvV, pv2] = npv_from_rates(cumsum(dt), qoV, qwiV, qwV, mPolyV, E);

R = struct();
R.E = E; R.P = P; R.slugPV = slugStar; R.cfrac = cStar; R.c_inj = cinj;
R.NpVerified = NpV; R.RF = NpV / R0.OOIP;
R.npvVerified = npvV; R.npvNull = npvNull;
R.dNPV = npvV - npvNull;
R.polyBill = pv2.polymer; R.poly_kg = pv2.poly_kg;
R.dNp_vs_null = NpV - R0.NpNull;
R.utility_kg_bbl = pv2.poly_kg / max(R.dNp_vs_null, eps) * bbl;
R.proxy_dNPV_table = dNPV; R.slugs = slugs; R.concs = concs;
R.walltime_min = tV/60;
save(fullfile(here, 'results', 'res_npv_polymer.mat'), '-v7', 'R');

% append to the verified design library, the accumulating truth set that the
% proxy calibration and the future learned surrogate both feed on
entry = struct('slugPV', slugStar, 'cfrac', cStar, 'c_inj', cinj, ...
               'Np', NpV, 'dNp', R.dNp_vs_null, 'npv', npvV, ...
               'dNPV', R.dNPV, 'poly_kg', R.poly_kg, ...
               'stamp', datestr(now, 'yyyy-mm-dd HH:MM')); %#ok<TNOW1,DATST>
if exist(vlib, 'file')
    VL = load(vlib); VD = VL.VD; VD(end+1) = entry;
else
    VD = entry;
end
save(vlib, '-v7', 'VD');

fprintf('\n=== REZULTATI I VERIFIKUAR NEN NPV ===\n');
fprintf('dizajni: slug %.1f PV me %.3g kg/m3\n', slugStar, cinj);
fprintf('Np %.6g m3, RF %.4f, rritja kundrejt nul %.5g m3 (%.2f%% OOIP)\n', ...
        NpV, R.RF, R.dNp_vs_null, 100*R.dNp_vs_null/R0.OOIP);
fprintf('NPV %.4g MUSD kundrejt nul %.4g MUSD: delta %+.4g MUSD\n', ...
        npvV/1e6, npvNull/1e6, R.dNPV/1e6);
fprintf('fatura polimerike %.3g MUSD per %.4g t; dobia %.3g kg/bbl shtese\n', ...
        R.polyBill/1e6, R.poly_kg/1000, R.utility_kg_bbl);
fprintf('koha e simulimit %.1f min\n', R.walltime_min);
fprintf('Saved: results/res_npv_polymer.mat\n');
progress_write('perfunduar', 100, sprintf('dNPV %+.1f MUSD', R.dNPV/1e6));

    function c = trapzcum(t, q)
        dtl = diff([0; t(:)]);
        c = sum(q(:) .* dtl);
    end
end
