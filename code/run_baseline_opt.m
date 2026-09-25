function run_baseline_opt(mode)
%RUN_BASELINE_OPT  Optimize the Egg waterflood into the article's baseline.
%
%   run_baseline_opt('probe')     times one cheap evaluation and projects the
%                                 campaign cost, nothing else
%   run_baseline_opt              the campaign: derivative free search over the
%                                 injection allocation, then verification of
%                                 the incumbent at full resolution
%
%   Decision variables: the allocation of the reference total injection rate
%   across the eight injectors, through a softmax map that keeps every rate
%   positive and the total fixed by construction. Fixing the total is the
%   protocol's fairness rule: the optimized baseline injects exactly the same
%   budget as the reference schedule, it only places it better. Producers keep
%   their reference controls.
%
%   The search runs on a coarsened schedule of the same horizon, and no number
%   from that cheap evaluator is ever reported: the incumbent and the reference
%   are both re simulated on the full 123 step schedule with identical solver
%   settings, and only that comparison is saved. Progress is checkpointed to
%   results/opt_progress.mat after every evaluation, so a killed run loses at
%   most one simulation.

if nargin < 1, mode = 'campaign'; end
here = fileparts(mfilename('fullpath'));
cd(here);

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat
mrstVerbose('off');

tc = TestCase('egg_wo');
model  = tc.model;
state0 = tc.state0;
schedF = tc.schedule;                       % the full 123 step schedule
W0 = schedF.control(1).W;
isProd = [W0.sign] < 0;
inj = find(~isProd);
Qtot = sum([W0(inj).val]);
day = 86400;

% the cheap evaluator's schedule: same horizon, same controls, coarse steps
dts = rampupTimesteps(sum(schedF.step.val), 120*day, 5);
schedC = schedF;
schedC.step.val = dts;
schedC.step.control = ones(numel(dts), 1);

pv  = model.operators.pv;
sw0 = state0.s(:, 1);
OOIP = sum(pv .* (1 - sw0));

nInj = numel(inj);
counter = 0;
best = struct('J', -inf, 'x', zeros(nInj, 1));

    function Np = evalAlloc(x, sched)
        w = exp(x(:));
        w = w / sum(w) * Qtot;
        Wc = W0;
        for ii = 1:nInj, Wc(inj(ii)).val = w(ii); end
        s2 = sched;
        for c = 1:numel(s2.control), s2.control(c).W = Wc; end
        wsl = simulateScheduleAD(state0, model, s2);
        dtl = s2.step.val;
        Np = 0;
        for k = 1:numel(wsl)
            Np = Np - sum([wsl{k}(isProd).qOs]) * dtl(k);
        end
    end

    function f = objLog(x)
        t1 = tic;
        Np = evalAlloc(x, schedC);
        counter = counter + 1;
        if Np > best.J, best.J = Np; best.x = x; end
        fprintf('[eval %3d] Np coarse %.6g m3, best %.6g, %.1f s\n', ...
                counter, Np, best.J, toc(t1));
        S = struct('counter', counter, 'bestJ', best.J, 'bestx', best.x); %#ok<NASGU>
        save(fullfile(here, 'results', 'opt_progress.mat'), '-v7', 'S');
        f = -Np;
    end

if strcmp(mode, 'probe')
    fprintf('=== PROBE: one cheap evaluation ===\n');
    fprintf('coarse schedule: %d steps over %.0f days\n', ...
            numel(dts), sum(dts)/day);
    t1 = tic;
    Np0 = evalAlloc(zeros(nInj, 1), schedC);
    te = toc(t1);
    fprintf('reference allocation on the coarse schedule: Np %.6g m3 in %.1f s\n', Np0, te);
    fprintf('projection: 40 evaluations about %.1f h, plus two full runs about %.0f min\n', ...
            40 * te / 3600, 2 * te * numel(schedF.step.val) / numel(dts) / 60);
    return
end

fprintf('=== BASELINE OPTIMIZATION CAMPAIGN ===\n');
fprintf('%d injectors, total rate fixed at %.4g m3/day; 40 evaluation budget\n', ...
        nInj, Qtot * day);
t0 = tic;

% a staggered start breaks the symmetry of the equal allocation, which would
% otherwise give the simplex nothing to react to
x0 = linspace(-0.3, 0.3, nInj)';
opts = optimset('Display', 'off', 'MaxFunEvals', 40, 'MaxIter', 30, ...
                'TolFun', 1e3, 'TolX', 0.05);
fminsearch(@objLog, x0, opts);

fprintf('search done after %d evaluations, %.1f h; verifying at full resolution\n', ...
        counter, toc(t0)/3600);

tv = tic;
NpRefFull = evalAlloc(zeros(nInj, 1), schedF);
NpOptFull = evalAlloc(best.x,        schedF);
fprintf('verification: two full runs in %.1f min\n', toc(tv)/60);

wOpt = exp(best.x); wOpt = wOpt / sum(wOpt) * Qtot;
R = struct();
R.nEval = counter;
R.xBest = best.x;
R.wOpt_m3day  = wOpt * day;
R.wRef_m3day  = repmat(Qtot/nInj, nInj, 1) * day;
R.NpRefFull = NpRefFull;
R.NpOptFull = NpOptFull;
R.gain = (NpOptFull - NpRefFull) / NpRefFull;
R.OOIP = OOIP;
R.RFref = NpRefFull / OOIP;
R.RFopt = NpOptFull / OOIP;
R.coarse_steps = numel(dts);
R.full_steps = numel(schedF.step.val);
R.walltime_h = toc(t0) / 3600;
save(fullfile(here, 'results', 'res_baseline_opt.mat'), '-v7', 'R');

fprintf('\nreference  Np %.6g m3, RF %.4f (full resolution)\n', NpRefFull, R.RFref);
fprintf('optimized  Np %.6g m3, RF %.4f (full resolution)\n', NpOptFull, R.RFopt);
fprintf('gain %.2f%% oil at the same injected budget\n', 100 * R.gain);
fprintf('wall time %.2f h\n', R.walltime_h);
fprintf('Saved: results/res_baseline_opt.mat\n');
end
