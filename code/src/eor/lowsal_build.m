function [model, state0p, W0, isProd, inj, P, model0] = lowsal_build(mode, realization, ovr)
%LOWSAL_BUILD  The single source of the low salinity construction.
%
%   Salt rides the polymer transport as a passive tracer: viscosity
%   multiplier one, adsorption zero, permeability reduction neutral, dead
%   pore space zero. The relative permeability interpolates between the
%   Egg's own high salinity curves, untouched, and a declared low salinity
%   family built from them by endpoint rescaling: the residual oil drops by
%   dSor and the water endpoint takes a modest water wet reduction. Both
%   families are compositions of the deck's own AD safe functions with
%   affine maps, so no new interpolation machinery enters.
%
%   Assumed inputs, not calibrated; Section 5.4 of the paper reports the
%   sensitivity of the result to them:
%     cHS   connate and high salinity injection, kg/m3 TDS
%     cLS   the low salinity injection, kg/m3 TDS
%     dSor  residual oil reduction under full low salinity
%     fwEnd water endpoint multiplier under full low salinity

if nargin < 1, mode = 'ls'; end
% Realization 0 is the base Egg deck every stored result of the article used;
% 1 to 100 are the ensemble members (Table 7 of the paper uses 1 to 10).
if nargin < 2, realization = 0; end

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat ad-eor
mrstVerbose('off');

tc = TestCase('egg_wo', 'realization', realization);
model0 = tc.model;
G = model0.G; rock = model0.rock; f = model0.fluid;
W0 = tc.schedule.control(1).W;
isProd = [W0.sign] < 0;
inj = find(~isProd);

P = struct();
P.cHS   = 35;      % kg/m3, seawater scale connate            [assumed]
P.cLS   = 1.75;    % kg/m3, twenty fold dilution              [assumed]
P.dSor  = 0.05;    % residual oil reduction at full dilution  [assumed]
P.fwEnd = 0.9;     % water endpoint multiplier at full dilution [assumed]
P.cTh   = P.cHS;   % salinity above which the high salinity curves apply
% Optional third argument: a struct whose fields replace the declared inputs
% above (dSor, fwEnd, cLS, cHS, cTh). Used by run_lowsal_sens.m only; every
% other caller passes two arguments and gets the declared values unchanged.
if nargin >= 3 && isstruct(ovr)
    fn = fieldnames(ovr);
    for kOvr = 1:numel(fn), P.(fn{kOvr}) = ovr.(fn{kOvr}); end
end

% endpoints of the Egg curves, read numerically from the functions
S = linspace(0, 1, 2001)';
krW0 = f.krW(S);
try, krO0 = f.krO(1 - S); catch, krO0 = f.krOW(1 - S); end
swc = S(find(krW0 > 1e-9, 1, 'first'));
sor = 1 - S(find(krO0 > 1e-9, 1, 'last'));
P.swc = swc; P.sorHS = sor; P.sorLS = max(sor - P.dSor, 0);

% the low salinity family: affine saturation maps into the high salinity
% curves; below its own residual the mapped argument sits below the high
% salinity residual and the curve is zero on its own
try, krO_HS = f.krO; catch, krO_HS = f.krOW; end
krW_HS = f.krW;
gO = @(sO) (sO - P.sorLS) .* (1 - swc - sor) ./ max(1 - swc - P.sorLS, 1e-9) + sor;
hW = @(sW) (sW - swc) .* (1 - swc - sor) ./ max(1 - swc - P.sorLS, 1e-9) + swc;
krO_LS = @(sO) krO_HS(gO(sO));
krW_LS = @(sW) P.fwEnd .* krW_HS(hW(sW));

P.mode = mode;
switch mode
    case 'ls'
        % salt rides the polymer species as a passive tracer
        f.cpmax   = P.cHS;
        f.muWMult = @(c) 1 + 0 .* c;
        f.ads     = @(c) 0 .* c;
        f.adsMax  = 1e-10;
        f.adsInx  = 1;
        f.dps     = 0;
        f.rrf     = 1;
        f.mixPar  = 1;
        f.rhoR    = 2650;
        f.saltVar = 'polymer';
    case 'combo'
        % the combination: cp carries REAL polymer, from the same declared
        % description every polymer run used, at the NPV optimal injection
        % concentration; the salt moves to the surfactant species, which
        % the neutralized chemistry leaves as a pure tracer, and the
        % relative permeability reads it from there
        [f, Ppoly] = polymer_description(f);
        P.poly = Ppoly;
        P.cinj_poly = 0.625 * Ppoly.c_inj;   % the verified NPV winner, 1.875 kg/m3
        f.saltVar = 'surfactant';
    otherwise
        error('lowsal_build: unknown mode %s', mode);
end

% the generic class insists on its surfactant machinery, so the surfactant
% is declared PRESENT AND NEUTRAL: constant interfacial tension keeps the
% capillary number microscopic and the miscibility weight at zero forever,
% the viscosity table is flat at the reference, adsorption is zero, and the
% two relperm families it wants are both the Egg family, so even if its
% interpolation ever fired it would interpolate a curve with itself
f.ift      = @(c) 0.05 + 0 .* c;
f.miscfact = @(x) 0 .* x;
f.muWSft   = @(c) f.muWr + 0 .* c;
f.surfads  = @(c) 0 .* c;
f.adsMaxSft = 1e-10;
f.adsInxSft = 1;
f.rhoRSft   = 2650;
f.csmax     = 100;
rock.regions = struct('saturation', ones(G.cells.num, 1), ...
                      'surfactant', 2 * ones(G.cells.num, 1));
f.krW = {f.krW, f.krW};
if isfield(f, 'krO'),  f.krO  = {f.krO,  f.krO};  end
if isfield(f, 'krOW'), f.krOW = {f.krOW, f.krOW}; end
assert(isfield(f, 'krPts'), 'lowsal_build: the Egg fluid carries no krPts');
f.krPts.w  = [f.krPts.w(1, :);  f.krPts.w(1, :)];
f.krPts.ow = [f.krPts.ow(1, :); f.krPts.ow(1, :)];

f.krW_HS = krW_HS;  f.krO_HS = krO_HS;
f.krW_LS = krW_LS;  f.krO_LS = krO_LS;
f.cHS = P.cTh;      f.cLS = P.cLS;

model = OilWaterLowSalModel(G, rock, f);
model.useCNVConvergence = true;
model.dsMaxAbs = 0.2;

state0p = tc.state0;
if strcmp(mode, 'ls')
    state0p.cp    = P.cHS * ones(G.cells.num, 1);   % connate brine is saline
    state0p.cpmax = state0p.cp;
    state0p.cs    = zeros(G.cells.num, 1);          % neutral surfactant, dormant
    state0p.csmax = zeros(G.cells.num, 1);
else
    state0p.cp    = zeros(G.cells.num, 1);          % no polymer in place
    state0p.cpmax = zeros(G.cells.num, 1);
    state0p.cs    = P.cHS * ones(G.cells.num, 1);   % connate brine is saline
    state0p.csmax = state0p.cs;
end

fprintf(['lowsal build: swc %.3f, sor HS %.3f -> LS %.3f, ' ...
         'salinity %g -> %g kg/m3\n'], swc, sor, P.sorLS, P.cHS, P.cLS);
end
