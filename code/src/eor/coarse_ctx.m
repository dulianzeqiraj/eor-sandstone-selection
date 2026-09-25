function ctx = coarse_ctx()
%COARSE_CTX  The one evaluator every route of the budget experiment shares.
%
%   Fairness in the experiment of Section 8.3 rests on all three routes
%   paying the same currency for the same function, so the evaluator is
%   built once here and consumed by the direct route, the physics proxy
%   route and the learned surrogate route alike. It is the polymer
%   construction the verified runs used, on the coarse schedule the proxy
%   was calibrated against, with the declared price deck.
%
%   The design vector is three dimensional and deliberately wider than the
%   proxy can see:
%       u(1) slug size in pore volumes injected, [0.2, 2.4]
%       u(2) concentration as a fraction of the declared c_inj, [0.125, 1]
%       u(3) start of polymer injection in pore volumes, [0, 1]
%   The third coordinate is the secondary against tertiary question. The
%   Buckley Leverett proxy of Section 8 carries no notion of when injection
%   starts, so this coordinate is exactly the blind spot the registered
%   hypothesis predicts, and it is in the space on purpose.

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat ad-eor
mrstVerbose('off');

tc = TestCase('egg_wo');
ctx.model0 = tc.model;
[fp, P] = polymer_description(tc.model.fluid);
ctx.P = P;
ctx.model = OilWaterPolymerModel(tc.model.G, tc.model.rock, fp);

st = tc.state0;
st.cp = zeros(tc.model.G.cells.num, 1);
st.cpmax = st.cp;
ctx.state0 = st;

ctx.W0 = tc.schedule.control(1).W;
ctx.isProd = [ctx.W0.sign] < 0;
ctx.inj = find(~ctx.isProd);
ctx.Qtot = sum([ctx.W0(ctx.inj).val]);
ctx.PV = sum(tc.model.operators.pv);
ctx.OOIP = sum(tc.model.operators.pv .* (1 - st.s(:,1)));
ctx.E = economics_deck();
ctx.nls = NonLinearSolver('useRelaxation', true, ...
                          'maxIterations', 40, 'maxTimestepCuts', 8);

day = 86400;
T = sum(tc.schedule.step.val);
ctx.dts = rampupTimesteps(T, 200*day, 5);
ctx.T = T;
% the smallest slug is set so the uniform evaluator resolves it: 0.4 pore
% volumes lasts about six hundred days, three steps of the schedule below,
% where 0.2 would have fallen inside one step and been simulated as a
% design nobody asked for
ctx.lb = [0.4, 0.125, 0.0];
ctx.ub = [2.4, 1.000, 1.0];
ctx.ledger = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
                      'results', 'call_ledger.mat');
end
