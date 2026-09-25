function ctx = spe10_ctx(varargin)
%SPE10_CTX  The SPE10 sector evaluator, same contract as coarse_ctx.
%
%   Builds the heterogeneity stress case the manuscript's Section 9.5 owes:
%   a sector of SPE10 model 2 restricted to Upper Ness layers, the fluvial
%   channel interval whose permeability contrast is far beyond the Egg's,
%   which is exactly what the stress test is for. The Tarbert interval
%   (layers 1 to 35) is smoother and would stress nothing.
%
%   Every field matches coarse_ctx so coarse_eval, the ledgers and the
%   analysis stages consume this context unchanged. The wells, fluid and
%   initial state are the spe10 module's own through setupSPE10_AD; only
%   the polymer description and the price deck are this study's, byte
%   identical to the Egg runs through their single sources.
%
%   Declared choices, all CALIBRATE flagged and printed by the wiring probe:
%     'layers'  Upper Ness window, default 46:50
%     'I','J'   areal window, default 1:60 and 1:110
%   The defaults give a sector near twice the Egg's cell count, so one
%   coarse evaluation costs on the order of an hour; widening the window is
%   a cost decision, not a code change.

% boot MRST before merge_options, which is itself an MRST function; with
% the old order this context only worked when a caller had booted MRST first
run(fullfile(mrst_root(), 'startup.m'));
mrstModule add spe10 ad-core ad-blackoil ad-props ad-eor
mrstVerbose('off');

opt = struct('layers', 46:50, 'I', 1:60, 'J', 1:110);
opt = merge_options(opt, varargin{:});

day = 86400;
T = 3600*day;   % the Egg protocol horizon, for comparability

[state0, model0, sched0] = setupSPE10_AD('layers', opt.layers, ...
                                         'I', opt.I, 'J', opt.J, ...
                                         'dt', 30*day, 'T', T);

ctx.model0 = model0;
[fp, P] = polymer_description(model0.fluid);
ctx.P = P;
ctx.model = OilWaterPolymerModel(model0.G, model0.rock, fp);

st = state0;
st.cp = zeros(model0.G.cells.num, 1);
st.cpmax = st.cp;
ctx.state0 = st;

ctx.W0 = sched0.control(1).W;
ctx.isProd = [ctx.W0.sign] < 0;
ctx.inj = find(~ctx.isProd);
ctx.Qtot = sum([ctx.W0(ctx.inj).val]);
ctx.PV = sum(model0.operators.pv);
ctx.OOIP = sum(model0.operators.pv .* (1 - st.s(:, 1)));
ctx.E = economics_deck();
ctx.nls = NonLinearSolver('useRelaxation', true, ...
                          'maxIterations', 40, 'maxTimestepCuts', 8);

ctx.dts = rampupTimesteps(T, 200*day, 5);   % the same 23 step coarse grid
ctx.T = T;
ctx.lb = [0.4, 0.125, 0.0];                 % the same design box as the Egg
ctx.ub = [2.4, 1.000, 1.0];
ctx.ledger = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
                      'results', 'spe10_call_ledger.mat');
ctx.opt = opt;
end
