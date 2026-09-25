function [model, state0p, W0, isProd, inj, cp_inj, cs_inj, model0] = sp_build()
%SP_BUILD  The single source of the SP construction on the Egg case.
%
%   Everything the probes and the production runs share: the chemistry read
%   from the shipped tutorial deck, the region constants collapsed with
%   declaration, the viscosity renormalization that protects the null test,
%   shear excluded to match the polymer line, the two family relative
%   permeability assembly, and the model itself. Change it here or nowhere.

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat ad-eor
mrstVerbose('off');

tc = TestCase('egg_wo');
model0 = tc.model;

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


W0 = tc.schedule.control(1).W;
isProd = [W0.sign] < 0;
inj = find(~isProd);
cp_inj = 2.0;      % kg/m3, the tutorial WPOLYMER value          [CALIBRATE]
cs_inj = 20.0;     % kg/m3, the tutorial WSURFACT value          [CALIBRATE]

state0p = tc.state0;
state0p.cp    = zeros(G.cells.num, 1);
state0p.cpmax = zeros(G.cells.num, 1);
state0p.cs    = zeros(G.cells.num, 1);
state0p.csmax = zeros(G.cells.num, 1);
model.useCNVConvergence = true;

% The interfacial tension table spans 4.7 decades, so the first Newton
% update of a surfactant step is violent enough to slam saturations into
% the [0, 1] walls, where the immiscible family's table extrapolation has
% zero slope and the Jacobian goes singular; the manual Newton walk of
% probe_sp_newton showed exactly this. Limiting the per iteration
% saturation change is the sanctioned remedy and costs only iterations.
model.dsMaxAbs = 0.2;
end
