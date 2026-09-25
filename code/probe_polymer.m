function probe_polymer()
%PROBE_POLYMER  Wiring test for polymer flooding on the Egg case.
%
%   Three jobs, none of them a result:
%     1. read the actual fluid of egg_wo and print it, so every later choice
%        starts from what the model really contains rather than from memory;
%     2. attach a declared polymer description to that fluid and build the
%        ad-eor polymer model;
%     3. run a short coarse smoke test and check the polymer mass balance,
%        injected equals in place plus adsorbed plus produced, which is the
%        cheapest loud detector of a miswired transport equation.
%
%   The polymer description here is a set of DECLARED INPUTS of this study,
%   in the range of the HPAM literature, and each carries a CALIBRATE note:
%   the values are fixed against Sheng (2011) during the calibration pass,
%   and nothing downstream treats them as measurements.

here = fileparts(mfilename('fullpath'));
cd(here);

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat ad-eor
mrstVerbose('off');

tc = TestCase('egg_wo');
model0 = tc.model;
G = model0.G; rock = model0.rock; f = model0.fluid;
state0 = tc.state0;
schedF = tc.schedule;
W0 = schedF.control(1).W;
isProd = [W0.sign] < 0;
day = 86400;

fprintf('=== 1. WHAT egg_wo ACTUALLY CONTAINS ===\n');
p_r = mean(state0.pressure);
fprintf('mean initial pressure: %.4g bar\n', p_r/1e5);
try, muW = f.muW(p_r); catch, muW = f.muW; end
try, muO = f.muO(p_r); catch, muO = f.muO; end
fprintf('water viscosity at that pressure: %.4g cp\n', muW/1e-3);
fprintf('oil viscosity at that pressure:   %.4g cp\n', muO/1e-3);
fprintf('endpoint viscosity ratio muO/muW: %.3g\n', muO/muW);
pv = model0.operators.pv;
fprintf('pore volume %.4g m3, injection total %.4g m3/day\n', ...
        sum(pv), sum([W0(~isProd).val])*day);

fprintf('\n=== 2. POLYMER MODEL CONSTRUCTION ===\n');
w = which('OilWaterPolymerModel');
if isempty(w)
    fprintf('OilWaterPolymerModel NOT on path; ad-eor classes visible:\n');
    d = dir(fullfile(mrst_root(), 'autodiff', 'ad-eor', 'models', '*.m'));
    for i = 1:numel(d), fprintf('  %s\n', d(i).name); end
    error('probe_polymer: polymer model class not found, see the list above');
end
fprintf('model class: %s\n', w);

% the polymer description comes from the single declared source, so the
% probe and the production run cannot drift apart
[fp, P] = polymer_description(f);
c_inj = P.c_inj; rhoRock = P.rhoRock;

try
    model = OilWaterPolymerModel(G, rock, fp);
    fprintf('OilWaterPolymerModel built\n');
catch ME
    fprintf('construction FAILED: %s\n', ME.message);
    rethrow(ME);
end

fprintf('\n=== 3. SMOKE TEST, EIGHT COARSE STEPS WITH POLYMER ===\n');
dts = rampupTimesteps(240*day, 60*day, 4);
Wp = W0;
inj = find(~isProd);
for i = 1:numel(Wp), Wp(i).cp = 0; end
for i = 1:numel(inj), Wp(inj(i)).cp = c_inj; end
sched = struct();
sched.control = struct('W', Wp);
sched.step.val = dts;
sched.step.control = ones(numel(dts), 1);

state0p = state0;
state0p.cp    = zeros(G.cells.num, 1);
state0p.cpmax = zeros(G.cells.num, 1);

t0 = tic;
try
    [ws, states] = simulateScheduleAD(state0p, model, sched);
    fprintf('smoke test PASSED: %d steps in %.1f min\n', numel(ws), toc(t0)/60);
catch ME
    fprintf('smoke test FAILED: %s\n', ME.message);
    rethrow(ME);
end

% polymer mass balance: injected = in place + adsorbed + produced
mInj = 0; mProd = 0;
for k = 1:numel(ws)
    for i = inj(:)'
        mInj = mInj + max(ws{k}(i).qWs, 0) * c_inj * dts(k);
    end
    for i = find(isProd)
        fl = ws{k}(i).flux;
        if size(fl, 2) > 1, fl = fl(:, 1); end
        mProd = mProd + sum(max(-fl, 0) .* states{k}.cp(W0(i).cells)) * dts(k);
    end
end
sF = states{end};
mCell = sum(pv .* sF.s(:,1) .* sF.cp);
mAds  = sum(model.operators.pv ./ rock.poro(model.G.cells.indexMap == model.G.cells.indexMap) .* 0); %#ok<NASGU>
% adsorbed mass: (1-phi)*rhoR*ads(c) integrated over bulk volume
bulk = G.cells.volumes;
poro = rock.poro;
mAds = sum(bulk .* (1 - poro) .* rhoRock .* fp.ads(sF.cp));
resid = (mInj - mProd - mCell - mAds) / max(mInj, eps);
fprintf('polymer mass: injected %.4g kg, produced %.4g kg, in place %.4g kg, adsorbed %.4g kg\n', ...
        mInj, mProd, mCell, mAds);
fprintf('mass balance residual: %.3g of injected\n', resid);
fprintf('\nprobe complete; the declared inputs above go to the full run unchanged\n');
end
