function run_combo()
%RUN_COMBO  Polymer in low salinity water: the combination, verified.
%
%   The draft's own claim, "low salinity brine as the make up water of a
%   polymer flood", measured. One new full resolution simulation: continuous
%   polymer at the NPV optimal concentration, carried by twenty fold diluted
%   water, against the stored null of the same model class. The polymer and
%   the salinity descriptions are byte identical to the ones their solo
%   verified runs used, so the synergy question is clean: does the
%   combination beat the sum of its parts?
%
%   The class swap price is declared up front: the solo polymer runs used
%   the legacy polymer class and this run uses the generic based low
%   salinity class, and the two agree at the null within 0.096 percent, so
%   synergy conclusions are read above that floor.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
progress_write('kombinimi', 2, 'ndertimi');

[model, state0p, W0, isProd, inj, P, model0] = lowsal_build('combo');
day = 86400; bbl = 0.158987;
tc = TestCase('egg_wo');
schedF = tc.schedule;
dt = schedF.step.val;
nT = numel(dt);
pv = model0.operators.pv;
OOIP = sum(pv .* (1 - state0p.s(:,1)));
E = economics_deck();

% ---- the live path check, both couplings ---------------------------------
Wchk = W0;
for i = 1:numel(Wchk), Wchk(i).cp = 0; Wchk(i).cs = P.cLS; end
forces = model.getValidDrivingForces();
forces.W = Wchk;
mv = model.validateModel(forces);
mid = @(st) setfield(st, 's', repmat([0.5, 0.5], size(st.s, 1), 1)); %#ok<SFLD>
stA = mv.validateState(mid(state0p));                   % saline, no polymer
stB = mid(state0p); stB.cs(:) = P.cLS;
stB = mv.validateState(stB);                            % diluted, no polymer
krA = mv.getProps(stA, 'RelativePermeability');
krB = mv.getProps(stB, 'RelativePermeability');
dO = max(abs(value(krA{2}) - value(krB{2})));
assert(dO > 1e-4, 'run_combo: salinity does not reach the relperm');
muA = mv.getProps(stA, 'Viscosity');
stC = mid(state0p); stC.cp(:) = P.cinj_poly;
stC = mv.validateState(stC);
muC = mv.getProps(stC, 'Viscosity');
rmu = max(value(muC{1}) ./ value(muA{1}));
assert(rmu > 5, 'run_combo: polymer does not reach the water viscosity');
fprintf('live path: salinity moves krO by %.4g, polymer multiplies muW by %.3g\n', ...
        dO, rmu);

% ---- the stored anchors --------------------------------------------------
L = load(fullfile(here, 'results', 'res_lowsal.mat'));
NpNull = L.R.NpNull; npvNull = L.R.npvNull;
fprintf('anchors: null Np %.6g m3, null NPV %.4g MUSD (same class family)\n', ...
        NpNull, npvNull/1e6);

% ---- the combination run -------------------------------------------------
Wc = W0;
for i = 1:numel(Wc), Wc(i).cp = 0; Wc(i).cs = P.cHS; end
for i = inj(:)', Wc(i).cp = P.cinj_poly; Wc(i).cs = P.cLS; end
schedC = schedF;
for c = 1:numel(schedC.control), schedC.control(c).W = Wc; end
fprintf('\n[kombinimi] polymer %.3g kg/m3 in %g to %g kg/m3 water, full schedule\n', ...
        P.cinj_poly, P.cHS, P.cLS);
nls = NonLinearSolver('useRelaxation', true);
t0 = tic;
afterFn = progress_afterstep('kombinimi: vrapimi', nT, 8, 95);
wsC = simulateScheduleAD(state0p, model, schedC, ...
                         'NonLinearSolver', nls, 'afterStepFn', afterFn);
n = numel(wsC);
qo = zeros(n,1); qw = zeros(n,1); qwi = zeros(n,1);
for k = 1:n
    qo(k)  = -sum([wsC{k}(isProd).qOs]);
    qw(k)  = -sum([wsC{k}(isProd).qWs]);
    qwi(k) =  sum([wsC{k}(~isProd).qWs]);
end
NpC = sum(qo .* dt);
fprintf('combination Np %.6g m3  (%.1f min)\n', NpC, toc(t0)/60);

% ---- economics: polymer tonnage plus desalination premium ----------------
tEdge = cumsum(dt);
mPoly = P.cinj_poly * qwi;                       % continuous injection
[npvC, parts] = npv_from_rates(tEdge, qo, qwi, qw, mPoly, E);
yr = 365.25*day;
disc = exp(-E.disc_yr * (tEdge - dt/2) / yr);
costPrem = E.lowsal_usd_m3 * sum(qwi .* dt .* disc);
npvC = npvC - costPrem;

dNp = NpC - NpNull;
dNPV = npvC - npvNull;
R = struct();
R.P = P; R.E = E;
R.NpNull = NpNull; R.NpC = NpC; R.dNp = dNp; R.dRF = dNp / OOIP;
R.OOIP = OOIP; R.RFc = NpC / OOIP;
R.npvNull = npvNull; R.npvC = npvC; R.dNPV = dNPV;
R.polyBill = parts.polymer; R.poly_kg = parts.poly_kg;
R.premium_MUSD = costPrem / 1e6;
R.qo = qo; R.qw = qw; R.qwi = qwi; R.dt = dt;
R.walltime_min = toc(t0)/60;
save(fullfile(here, 'results', 'res_combo.mat'), '-v7', 'R');

% the synergy reading, with the cross class floor stated
dPoly = 27.17;   % MUSD, verified solo continuous polymer, legacy class
dLS   = L.R.dNPV / 1e6;
fprintf('\n=== KOMBINIMI, REZOLUCION I PLOTE, KUNDREJT NUL ===\n');
fprintf('nafta shtese %.5g m3 (%.2f%% OOIP), RF %.4f\n', dNp, 100*R.dRF, R.RFc);
fprintf('NPV %.4g kundrejt %.4g MUSD: delta %+.4g MUSD\n', ...
        npvC/1e6, npvNull/1e6, dNPV/1e6);
fprintf('fatura polimerike %.3g MUSD (%.4g t), primi %.3g MUSD\n', ...
        R.polyBill/1e6, R.poly_kg/1000, R.premium_MUSD);
fprintf('\nsinergjia: kombinimi %+.4g kundrejt shumes se pjeseve %+.4g MUSD\n', ...
        dNPV/1e6, dPoly + dLS);
fprintf('(krahasim nder klasa me dysheme 0.096%% te nul-it, rreth 0.5 MUSD)\n');
fprintf('Saved: results/res_combo.mat\n');
progress_write('perfunduar', 100, sprintf('dNPV %+.1f MUSD', dNPV/1e6));
end
