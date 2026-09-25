function probe_spe10_wiring()
%PROBE_SPE10_WIRING  The cheap gate before any long SPE10 run.
%
%   Three questions, answered in minutes and printed rather than assumed:
%
%   1. Does the SPE10 rock dataset exist locally? getSPE10rock needs the
%      module's .mat data; if it is missing this probe says so and stops,
%      instead of a long run failing an hour in.
%   2. What does the sector actually contain? Cells, wells, pore volume,
%      permeability contrast, all printed, because the manuscript's own TBD
%      note demands the layer selection be documented, not implied.
%   3. Does the polymer coupling reach the physics on this grid, and do
%      three coarse steps converge? The same live path check the Egg combo
%      run performs, then a three step truncated simulation.
%
%   Also answers whether the Buckley Leverett proxy can be built here:
%   bl_proxy_setup() is Egg wired, so the proxy route stays OFF for SPE10
%   unless this probe is extended; the budget driver defaults accordingly.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
% boot MRST the same way every driver does; without this the probe's first
% step dies on a missing mrstModule instead of answering its question
run(fullfile(mrst_root(), 'startup.m'));

% ---- 1. the dataset -------------------------------------------------------
try
    mrstModule add spe10
    rock1 = getSPE10rock(1);   % one layer, cheap
    fprintf('dataset: SPE10 rock present, layer 1 read, %d cells\n', ...
            numel(rock1.poro));
catch me
    fprintf(2, ['dataset MISSING: %s\n' ...
        'fetch it once with mrstDatasetGUI or the spe10 module''s ' ...
        'make_spe10_data, then rerun this probe\n'], me.message);
    return
end

% ---- 2. the sector, printed -----------------------------------------------
t0 = tic;
ctx = spe10_ctx();
G = ctx.model0.G;
k = ctx.model0.rock.perm(:, 1);
fprintf('sector: layers %s, I %d:%d, J %d:%d\n', mat2str(ctx.opt.layers), ...
        ctx.opt.I(1), ctx.opt.I(end), ctx.opt.J(1), ctx.opt.J(end));
fprintf('grid: %d active cells (Egg has 18553)\n', G.cells.num);
fprintf('wells: %d injectors, %d producers, from the spe10 module base case\n', ...
        sum(~ctx.isProd), sum(ctx.isProd));
for i = 1:numel(ctx.W0)
    fprintf('  %-6s sign %+d, type %s, val %.4g\n', ctx.W0(i).name, ...
            ctx.W0(i).sign, ctx.W0(i).type, ctx.W0(i).val);
end
fprintf('pore volume %.4g m3, OOIP %.4g m3\n', ctx.PV, ctx.OOIP);
fprintf('perm contrast in sector: min %.3g, max %.3g, ratio %.3g\n', ...
        min(k), max(k), max(k)/max(min(k), eps));
fprintf('injected volume over horizon: %.2f PV (Egg protocol runs 2.41)\n', ...
        ctx.Qtot * ctx.T / ctx.PV);

% ---- 3. the live path and three coarse steps ------------------------------
% The legacy OilWaterPolymerModel applies muWMult inside the equation
% assembly (getFluxAndPropsWaterPolymer_BO), not in the Viscosity state
% function, so a getProps based check reads 1.0 on a live coupling. The
% check that cannot be fooled: the declared multiplier read directly from
% the description, then three coarse steps with and without polymer, which
% must move the rate controlled injector's pressure and transport the
% concentration into the field.
rmu = ctx.model.fluid.muWMult(ctx.P.c_inj);
assert(rmu > 5, 'probe_spe10_wiring: muWMult(c_inj) is %.3g, description dead', rmu);
fprintf('description: muWMult(c_inj) = %.3g, Todd Longstaff mixPar %.2g\n', ...
        rmu, ctx.model.fluid.mixPar);

    function [bhp, cpMax] = threeSteps(cpw)
        W = ctx.W0;
        for i = 1:numel(W), W(i).cp = 0; end
        for i = ctx.inj(:)', W(i).cp = cpw; end
        sched = struct();
        sched.control = struct('W', W);
        sched.step.val = ctx.dts(1:3);
        sched.step.control = ones(3, 1);
        [ws, st] = simulateScheduleAD(ctx.state0, ctx.model, sched, ...
                                      'NonLinearSolver', ctx.nls);
        bhp = ws{end}(ctx.inj(1)).bhp;
        cpMax = max(st{end}.cp);
    end

[bhpN, cpN] = threeSteps(0);
[bhpP, cpP] = threeSteps(ctx.P.c_inj);
fprintf('three coarse steps, null:    injector bhp %.4g bar, max cp %.3g\n', bhpN/1e5, cpN);
fprintf('three coarse steps, polymer: injector bhp %.4g bar, max cp %.3g\n', bhpP/1e5, cpP);
assert(cpP > 0.5*ctx.P.c_inj && cpN == 0, ...
       'probe_spe10_wiring: polymer is not transported into the field');
assert(bhpP > bhpN, ...
       'probe_spe10_wiring: polymer does not raise the injector pressure');
fprintf('live path: polymer raises injector bhp by %.3g bar and reaches cp %.3g kg/m3  (%.1f min total)\n', ...
        (bhpP - bhpN)/1e5, cpP, toc(t0)/60);
fprintf('proxy route: bl_proxy_setup() is Egg wired; OFF for SPE10 until adapted\n');
fprintf('probe PASSED; run_spe10_budget may be launched\n');
end
