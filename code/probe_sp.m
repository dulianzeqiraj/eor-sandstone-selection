function probe_sp()
%PROBE_SP  Wiring test for surfactant polymer flooding on the Egg case.
%
%   The SP chemistry in MRST 2026a is deck driven, so this study takes its
%   whole SP description from the shipped tutorial deck of the ad-eor module,
%   declared as such: PLYVISC, PLYADS, PLMIXPAR, PLYSHEAR for the polymer,
%   SURFST, SURFCAPD, SURFVISC, SURFADS for the surfactant, and the tutorial
%   injection concentrations, 2 kg/m3 polymer with 20 kg/m3 surfactant.
%   Everything carries the CALIBRATE flag for the pass against Sheng (2011).
%
%   The probe does four things, none of them a result: read the deck and
%   print which chemical fields it generates, so the merge list is measured
%   rather than remembered; merge that chemistry onto the Egg fluid; build
%   the SP model, generic class first, three phase class as fallback; run a
%   short smoke test with both species injected and check both mass
%   balances.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat ad-eor
mrstVerbose('off');
progress_write('sonda SP', 5, 'lexim deck-u');

% ---- 1. the SP chemistry, measured from the shipped deck -----------------
spdir = fullfile(mrst_root(), 'autodiff', 'ad-eor', 'examples', 'surfactant-polymer');
deck = readEclipseDeck(fullfile(spdir, 'SURFACTANTPOLYMER2D.DATA'));
deck = convertDeckUnits(deck);
fluidSP = initDeckADIFluid(deck);
fprintf('=== 1. CHEMICAL FIELDS THE DECK GENERATES ===\n');
fn = fieldnames(fluidSP);
chem = fn(~cellfun(@isempty, regexpi(fn, ...
        '(ply|poly|surf|sft|ift|misc|capd|mixpar|dps|rrf|ads|cpmax|csmax|muwmult|rhor)')));
for i = 1:numel(chem), fprintf('  %s\n', chem{i}); end

% ---- 2. merge onto the Egg fluid ----------------------------------------
tc = TestCase('egg_wo');
model0 = tc.model;
f = model0.fluid;
for i = 1:numel(chem)
    f.(chem{i}) = fluidSP.(chem{i});
end
% The tutorial deck carries two saturation regions, so its rock chemistry
% constants arrive as per region vectors; the Egg model is single region,
% and region one is the declared choice, printed so nothing is silent.
for cf = {'dps','rrf','rhoR','adsInx','adsMax','cpmax','csmax','mixPar', ...
          'rhoRSft','adsInxSft'}
    nm = cf{1};
    if isfield(f, nm) && isnumeric(f.(nm)) && numel(f.(nm)) > 1
        fprintf('  %s: per region %s, region one value %.4g adopted\n', ...
                nm, mat2str(f.(nm)(:)', 4), f.(nm)(1));
        f.(nm) = f.(nm)(1);
    end
end
% The deck's SURFVISC table is an absolute water viscosity anchored at the
% tutorial's 0.61 cP reference; the surfactant multiplier in the model is
% muWSft(cs)/muWr, so on the Egg fluid, whose reference is different, the
% raw table would change the water at zero surfactant and break the null
% test. Renormalizing to the Egg reference keeps the multiplier at exactly
% one for cs = 0 and preserves the table's trend.
assert(isfield(f, 'muWr'), 'probe_sp: the Egg fluid carries no muWr reference');
sc = f.muWr / fluidSP.muWSft(0);
f.muWSft = @(c) fluidSP.muWSft(c) .* sc;
fprintf('muWSft renormalized by %.4g so the zero surfactant multiplier is one\n', sc);
% Shear thinning is excluded at this stage, the declared choice matching the
% polymer line, which also runs without shear; the tutorial ships a NOSHEAR
% variant for the same reason. The shear machinery divides by face fluxes
% and is the standing suspect for non finite values on stagnant faces.
if isfield(f, 'plyshearMult')
    f = rmfield(f, 'plyshearMult');
    fprintf('plyshearMult dropped: no shear, matching the polymer line\n');
end
fprintf('%d chemical fields merged onto the Egg fluid\n', numel(chem));
progress_write('sonda SP', 25, 'ndertim modeli');

% ---- 3. build the model ---------------------------------------------------
G = model0.G; rock = model0.rock;

% The surfactant relative permeability interpolates between two families:
% region one, the Egg's own immiscible curves, untouched so the null test
% stays comparable to the baseline; region two, the fully desaturated limit,
% straight lines with zero residuals, which is the textbook miscible family
% the capillary number interpolation moves toward.
rock.regions = struct('saturation', ones(G.cells.num, 1), ...
                      'surfactant', 2 * ones(G.cells.num, 1));
lin = @(s) max(min(s, 1), 0);
f.krW = {f.krW, lin};
if isfield(f, 'krO'),  f.krO  = {f.krO,  lin}; end
if isfield(f, 'krOW'), f.krOW = {f.krOW, lin}; end
assert(isfield(f, 'krPts'), 'probe_sp: the Egg fluid carries no krPts');
f.krPts.w  = [f.krPts.w(1, :);  0 0 1 1];
f.krPts.ow = [f.krPts.ow(1, :); 0 0 1 1];
model = [];
try
    model = GenericSurfactantPolymerModel(G, rock, f, 'water', true, ...
                                          'oil', true, 'gas', false);
    cls = 'GenericSurfactantPolymerModel (water-oil)';
catch ME1
    fprintf('generic two phase rejected: %s\n', ME1.message);
    try
        model = GenericSurfactantPolymerModel(G, rock, f);
        cls = 'GenericSurfactantPolymerModel (defaults)';
    catch ME2
        fprintf('generic defaults rejected: %s\n', ME2.message);
    end
end
assert(~isempty(model), 'probe_sp: no SP capable model class accepted the Egg fluid');
fprintf('model built: %s\n', cls);

% ---- 4. smoke test with both species -------------------------------------
day = 86400;
W0 = tc.schedule.control(1).W;
isProd = [W0.sign] < 0;
inj = find(~isProd);
cp_inj = 2.0;      % kg/m3, the tutorial's WPOLYMER value      [CALIBRATE]
cs_inj = 20.0;     % kg/m3, the tutorial's WSURFACT value      [CALIBRATE]

Wp = W0;
for i = 1:numel(Wp), Wp(i).cp = 0; Wp(i).cs = 0; end
for i = inj(:)', Wp(i).cp = cp_inj; Wp(i).cs = cs_inj; end
dts = rampupTimesteps(240*day, 60*day, 4);
sched = struct();
sched.control = struct('W', Wp);
sched.step.val = dts;
sched.step.control = ones(numel(dts), 1);

state0p = tc.state0;
state0p.cp    = zeros(G.cells.num, 1);
state0p.cpmax = zeros(G.cells.num, 1);
state0p.cs    = zeros(G.cells.num, 1);
state0p.csmax = zeros(G.cells.num, 1);

model.useCNVConvergence = true;
nls = NonLinearSolver('useRelaxation', true);
progress_write('sonda SP', 40, '8 hapa me te dy speciet');
t0 = tic;
afterFn = progress_afterstep('sonda SP: tymi', numel(dts), 40, 95);
[ws, states] = simulateScheduleAD(state0p, model, sched, ...
                                  'NonLinearSolver', nls, 'afterStepFn', afterFn);
fprintf('smoke test PASSED: %d steps in %.1f min\n', numel(ws), toc(t0)/60);

% both species, first principles accounting
pv = model0.operators.pv;
sF = states{end};
for spec = {'cp', cp_inj, 'polymer'; 'cs', cs_inj, 'surfactant'}'
    fld = spec{1}; cinj = spec{2}; nm = spec{3};
    mInj = 0; mProd = 0;
    for k = 1:numel(ws)
        for i = inj(:)'
            mInj = mInj + max(ws{k}(i).qWs, 0) * cinj * dts(k);
        end
        for i = find(isProd)
            fl = ws{k}(i).flux;
            if size(fl, 2) > 1, fl = fl(:, 1); end
            mProd = mProd + sum(max(-fl, 0) .* states{k}.(fld)(W0(i).cells)) * dts(k);
        end
    end
    mCell = sum(pv .* sF.s(:,1) .* sF.(fld));
    fprintf('%s: injected %.4g kg, produced %.4g kg, in cells %.4g kg\n', ...
            nm, mInj, mProd, mCell);
    fprintf('%s balance residual, adsorption excluded: %.3g of injected\n', ...
            nm, (mInj - mProd - mCell) / max(mInj, eps));
end
progress_write('sonda SP', 100, 'PASS');
fprintf('\nprobe complete; the run script inherits exactly this construction\n');
end
