function pxy = bl_proxy_setup()
%BL_PROXY_SETUP  Build the proxy's inputs from the real model, in seconds.
%
%   Reads the Egg case, evaluates its actual relative permeability and
%   viscosity functions on a saturation grid, runs one pressure solve worth
%   of flow diagnostics for the injector producer decomposition and the
%   F Phi heterogeneity curve, and pulls the polymer constants from the
%   declared description. No literature value is typed here; everything is
%   read from the objects the full simulations use.
%
%   The two calibration knobs start at neutral values and are overwritten by
%   bl_proxy_calibrate against full resolution runs:
%     Dads        adsorption retardation strength, starts from the declared
%                 adsorption capacity
%     gammaChase  fraction of the polymer benefit retained by the chase,
%                 starts at 0.5 and is fitted

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat diagnostics
mrstVerbose('off');

tc = TestCase('egg_wo');
model = tc.model;
G = model.G; rock = model.rock; f = model.fluid;
state0 = tc.state0;
W0 = tc.schedule.control(1).W;
isProd = [W0.sign] < 0;
inj = find(~isProd);
day = 86400;

% ---- fluid, evaluated from the model's own functions ---------------------
S = linspace(0, 1, 501)';
p_r = mean(state0.pressure);
try, muW = f.muW(p_r); catch, muW = f.muW; end
try, muO = f.muO(p_r); catch, muO = f.muO; end
krW = f.krW(S);
try
    krO = f.krO(1 - S);
catch
    krO = f.krOW(1 - S);
end
swc = S(find(krW > 1e-9, 1, 'first'));
sor = 1 - S(find(krO > 1e-9, 1, 'last'));

% ---- one pressure solve of diagnostics -----------------------------------
% incompressible TPFA pressure with the schedule's wells gives the tracer
% partition and time of flight in a few seconds
mrstModule add incomp
fluidI = initSimpleFluid('mu', [muW, muO], 'rho', [1000, 900], 'n', [2, 2]);
stateI = initState(G, W0, p_r, [0.1, 0.9]);
T = computeTrans(G, rock);
stateI = incompTPFA(stateI, G, T, fluidI, 'wells', W0);
D = computeTOFandTracer(stateI, G, rock, 'wells', W0);

% pair volumes and rates: injector tracer times pore volume, injector rate
pv = model.operators.pv;
nI = numel(inj);
pairVol = zeros(nI, 1); pairRate = zeros(nI, 1);
for i = 1:nI
    col = find(D.inj == inj(i), 1);
    pairVol(i)  = sum(pv .* max(D.itracer(:, col), 0));
    pairRate(i) = W0(inj(i)).val;
end

% F Phi curve of the whole field, discretized into tubes
[F, Phi] = computeFandPhi(pv, D.tof);
nTube = 20;
edges = linspace(0, 1, nTube + 1);
tubeF = diff(interp1(Phi, F, edges, 'linear', 'extrap'));
tubePhi = diff(edges);
tubeF = max(tubeF, 1e-6); tubeF = tubeF / sum(tubeF);

% ---- polymer constants from the declared description ---------------------
[~, P] = polymer_description(f);
poroMean = sum(pv) / sum(G.cells.volumes);
Dads = (1 - poroMean) / poroMean * P.rhoRock * P.adsMax / P.c_inj;

pxy = struct();
pxy.S = S; pxy.krW = krW; pxy.krO = krO;
pxy.muW = muW; pxy.muO = muO;
pxy.swc = swc; pxy.sor = sor;
pxy.pairVol = pairVol; pxy.pairRate = pairRate;
pxy.nTube = nTube; pxy.tubeF = tubeF(:); pxy.tubePhi = tubePhi(:);
pxy.tHorizon = sum(tc.schedule.step.val);
pxy.muMult = P.muMult;
pxy.Dads = Dads;
pxy.gammaChase = 0.5;          % neutral start, calibrated against full runs
pxy.PV = sum(pv);
pxy.OOIP = sum(pv .* (1 - state0.s(:,1)));
pxy.Qtot_m3day = sum([W0(inj).val]) * day;
save(fullfile(fileparts(mfilename('fullpath')), '..', '..', 'results', ...
     'res_proxy_setup.mat'), '-v7', 'pxy');
fprintf('proxy built: %d pairs, %d tubes, swc %.3f, sor %.3f, muO/muW %.3g\n', ...
        nI, nTube, swc, sor, muO/muW);
fprintf('Saved: results/res_proxy_setup.mat\n');
end
