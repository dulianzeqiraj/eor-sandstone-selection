function probe_s_legacy()
%PROBE_S_LEGACY  Surfactant flooding through the legacy class.
%
%   The generic surfactant polymer class produces an exactly singular system
%   on this configuration, established by the null vector analysis of
%   probe_sp_newton and documented for an upstream report. This probe takes
%   the identical assembled fluid, the identical rock with its two relperm
%   regions, and the identical wells, and swaps only the model class for the
%   legacy OilWaterSurfactantModel, whose function based equations predate
%   the state function framework and shipped with working examples for
%   years. Surfactant only by construction; the polymer fields riding along
%   in the fluid are ignored by this class.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

[modelG, state0p, W0, isProd, inj, ~, cs_inj, model0] = sp_build(); %#ok<ASGLU>
day = 86400;

model = OilWaterSurfactantModel(modelG.G, modelG.rock, modelG.fluid);
model.useCNVConvergence = true;
model.dsMaxAbs = 0.2;
fprintf('legacy model built: %s\n', class(model));

Wp = W0;
for i = 1:numel(Wp), Wp(i).cs = 0; end
for i = inj(:)', Wp(i).cs = cs_inj; end
dts = rampupTimesteps(240*day, 60*day, 4);
sched = struct();
sched.control = struct('W', Wp);
sched.step.val = dts;
sched.step.control = ones(numel(dts), 1);

state0s = rmfield(state0p, intersect({'cp', 'cpmax'}, fieldnames(state0p)));

nls = NonLinearSolver('useRelaxation', true);
progress_write('sonda S legacy', 20, '8 hapa me surfaktant');
t0 = tic;
afterFn = progress_afterstep('sonda S legacy', numel(dts), 20, 90);
[ws, states] = simulateScheduleAD(state0s, model, sched, ...
                                  'NonLinearSolver', nls, 'afterStepFn', afterFn);
fprintf('smoke test PASSED: %d steps in %.1f min\n', numel(ws), toc(t0)/60);

% surfactant mass balance, first principles
pv = model0.operators.pv;
sF = states{end};
mInj = 0; mProd = 0;
for k = 1:numel(ws)
    for i = inj(:)'
        mInj = mInj + max(ws{k}(i).qWs, 0) * cs_inj * dts(k);
    end
    for i = find(isProd)
        fl = ws{k}(i).flux;
        if size(fl, 2) > 1, fl = fl(:, 1); end
        mProd = mProd + sum(max(-fl, 0) .* states{k}.cs(W0(i).cells)) * dts(k);
    end
end
mCell = sum(pv .* sF.s(:,1) .* sF.cs);
fprintf('surfactant: injected %.4g kg, produced %.4g kg, in cells %.4g kg\n', ...
        mInj, mProd, mCell);
fprintf('balance residual, adsorption excluded: %.3g of injected\n', ...
        (mInj - mProd - mCell) / max(mInj, eps));
progress_write('sonda S legacy', 100, 'PASS');
fprintf('\nlegacy surfactant construction is viable; run_s inherits it\n');
end
