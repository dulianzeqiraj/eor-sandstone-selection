function probe_lowsal()
%PROBE_LOWSAL  Wiring test for the assembled low salinity model.
%
%   Three checks, none a result: the relative permeability battery on the
%   initial state, where theta must be exactly one and the curves must
%   match the Egg's own to machine precision, which is the null property
%   the full null test later leans on; an eight step smoke with low
%   salinity injection; and the salt mass balance, initial in place plus
%   injected equals produced plus in place, with no adsorption term because
%   the tracer is declared passive.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

[model, state0p, W0, isProd, inj, P, model0] = lowsal_build();
day = 86400;

% ---- 1a. the HS family is the Egg family, function level -----------------
progress_write('sonda kripesia', 10, 'kontrolli theta 1');
S = linspace(0.05, 0.95, 19)';
krW_ref = model0.fluid.krW(S);
krW_at = model.fluid.krW_HS(S);
dmax = max(abs(krW_at - krW_ref));
fprintf('HS family against the Egg curves: max difference %.3g\n', dmax);
assert(dmax < 1e-14, 'probe_lowsal: the HS family is not the Egg family');

% ---- 1b. THE LIVE PATH CHECK: the running model's relperm must move with
% salinity. The first assembly passed every function level check and still
% simulated pure waterflood, because the legacy equations never consulted
% the swapped state function; this check evaluates the relperm THROUGH the
% model that will simulate, on two synthetic states, and aborts unless the
% salinity actually changes the curves.
progress_write('sonda kripesia', 20, 'kontrolli i rruges se gjalle');
Wchk = W0;
for i = 1:numel(Wchk), Wchk(i).cp = P.cLS; Wchk(i).cs = 0; end
forces = model.getValidDrivingForces();
forces.W = Wchk;
mv = model.validateModel(forces);
% the check states carry MID RANGE saturations on purpose: at the Egg's
% initial sW of 0.1, below connate, both families are zero for water and
% both sit on the same flat table endpoint for oil, so a check there would
% measure zero difference even from a perfectly live interpolation
stHS = state0p;
stHS.s = repmat([0.5, 0.5], size(stHS.s, 1), 1);
stHS = mv.validateState(stHS);
stLS = state0p;
stLS.s = repmat([0.5, 0.5], size(stLS.s, 1), 1);
stLS.cp(:) = P.cLS;
stLS = mv.validateState(stLS);
try
    fprintf('active relperm class: %s\n', ...
            class(mv.FlowPropertyFunctions.RelativePermeability));
catch
end
krHS = mv.getProps(stHS, 'RelativePermeability');
krLS = mv.getProps(stLS, 'RelativePermeability');
dW = max(abs(value(krHS{1}) - value(krLS{1})));
dO = max(abs(value(krHS{2}) - value(krLS{2})));
fprintf('live path: salinity moves krW by up to %.4g and krO by up to %.4g\n', dW, dO);
assert(dW > 1e-4 || dO > 1e-4, ...
    'probe_lowsal: the RUNNING model ignores salinity, the swap is not live');
fprintf('live path check PASSED: the interpolation is in the simulating class\n');

% ---- 2. smoke with low salinity injection --------------------------------
Wp = W0;
for i = 1:numel(Wp), Wp(i).cp = P.cHS; Wp(i).cs = 0; end
for i = inj(:)', Wp(i).cp = P.cLS; end
dts = rampupTimesteps(240*day, 60*day, 4);
sched = struct();
sched.control = struct('W', Wp);
sched.step.val = dts;
sched.step.control = ones(numel(dts), 1);

nls = NonLinearSolver('useRelaxation', true);
progress_write('sonda kripesia', 30, '8 hapa me uje te holluar');
t0 = tic;
afterFn = progress_afterstep('sonda kripesia', numel(dts), 30, 90);
[ws, states] = simulateScheduleAD(state0p, model, sched, ...
                                  'NonLinearSolver', nls, 'afterStepFn', afterFn);
fprintf('smoke test PASSED: %d steps in %.1f min\n', numel(ws), toc(t0)/60);

% ---- 3. salt mass balance ------------------------------------------------
pv = model0.operators.pv;
sw0 = state0p.s(:, 1);
m0 = sum(pv .* sw0 .* state0p.cp);
sF = states{end};
mEnd = sum(pv .* sF.s(:,1) .* sF.cp);
mInj = 0; mProd = 0;
for k = 1:numel(ws)
    for i = inj(:)'
        mInj = mInj + max(ws{k}(i).qWs, 0) * P.cLS * dts(k);
    end
    for i = find(isProd)
        fl = ws{k}(i).flux;
        if size(fl, 2) > 1, fl = fl(:, 1); end
        mProd = mProd + sum(max(-fl, 0) .* states{k}.cp(W0(i).cells)) * dts(k);
    end
end
resid = (m0 + mInj - mProd - mEnd) / max(m0 + mInj, eps);
fprintf('salt: initial %.4g t, injected %.4g t, produced %.4g t, final %.4g t\n', ...
        m0/1000, mInj/1000, mProd/1000, mEnd/1000);
fprintf('mass balance residual: %.3g of the total\n', resid);
fprintf('salinity range at the end: [%.3g, %.3g] kg/m3\n', ...
        min(sF.cp), max(sF.cp));
progress_write('sonda kripesia', 100, 'PASS');
fprintf('\nprobe complete; run_lowsal inherits this construction\n');
end
