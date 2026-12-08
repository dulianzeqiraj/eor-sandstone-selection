function run_baseline()
%RUN_BASELINE  The Egg reference waterflood, packaged and persisted.
%
%   Runs the egg_wo case of the MRST test suite and saves what the later
%   stages read: the produced oil trajectory, the injected water, the oil in
%   place of the initial state, and the recovery factor of the reference
%   schedule. Producers are identified by well sign, never by their position
%   in the well list, because that ordering is the test suite's choice and
%   nothing downstream should depend on it.
%
%   This is the reference schedule with equal injection rates. A
%   reallocation of the rates between the injectors was tested by
%   run_baseline_diag.m and changed the oil recovery by 0.02 percent
%   (Section 5.2 of the paper), so the equal-rate waterflood is the
%   reference of every case.

here = fileparts(mfilename('fullpath'));
cd(here);

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat

t0 = tic;
tc = TestCase('egg_wo');
G = tc.model.G;
fprintf('=== EGG REFERENCE WATERFLOOD ===\n');
fprintf('grid: %d active cells\n', G.cells.num);

W = tc.schedule.control(1).W;
isProd = [W.sign] < 0;
fprintf('wells: %d injectors, %d producers, identified by sign\n', ...
        sum(~isProd), sum(isProd));

% simulatePackedProblem reuses a complete stored run of the same problem, so
% calling this after the wiring probe does not pay the simulation twice
problem = tc.getPackedSimulationProblem();
simulatePackedProblem(problem);
ws = getPackedSimulatorOutput(problem);

dt = tc.schedule.step.val;
nT = numel(ws);
qOprod = zeros(nT, 1);
qWprod = zeros(nT, 1);
qWinj  = zeros(nT, 1);
for k = 1:nT
    qOprod(k) = -sum([ws{k}(isProd).qOs]);
    qWprod(k) = -sum([ws{k}(isProd).qWs]);
    qWinj(k)  =  sum([ws{k}(~isProd).qWs]);
end
Np = sum(qOprod .* dt);
Wi = sum(qWinj  .* dt);
Wp = sum(qWprod .* dt);

pv  = tc.model.operators.pv;
sw0 = tc.state0.s(:, 1);
OOIP = sum(pv .* (1 - sw0));          % oil in place, reservoir volumes
PV   = sum(pv);

R = struct();
R.ncell = G.cells.num;
R.nstep = nT;
R.dt = dt;
R.qOprod = qOprod;  R.qWprod = qWprod;  R.qWinj = qWinj;
R.Np = Np;  R.Wi = Wi;  R.Wp = Wp;
R.OOIP = OOIP;  R.PV = PV;
R.RF = Np / OOIP;
R.wct_end = qWprod(end) / max(qWprod(end) + qOprod(end), eps);
R.days = sum(dt) / 86400;
R.walltime_s = toc(t0);
save(fullfile(here, 'results', 'res_baseline.mat'), '-v7', 'R');

fprintf('schedule: %d steps over %.0f days\n', nT, R.days);
fprintf('pore volume %.4g m3, oil in place %.4g m3, reservoir volumes\n', PV, OOIP);
fprintf('injected water  %.4g m3, %.3f pore volumes\n', Wi, Wi / PV);
fprintf('produced oil    %.4g m3\n', Np);
fprintf('recovery factor %.4f of the oil in place, reference schedule\n', R.RF);
fprintf('final water cut %.4f\n', R.wct_end);
fprintf('wall time %.1f min\n', R.walltime_s / 60);
fprintf('Saved: results/res_baseline.mat\n');
end
