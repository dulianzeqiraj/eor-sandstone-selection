function run_baseline_diag()
%RUN_BASELINE_DIAG  Optimize the Egg injection allocation by flow diagnostics.
%
%   The streamline efficiency workflow of Thiele and Batycky, on MRST's flow
%   diagnostics: simulate the flood once on the cheap coarse schedule, read
%   each injector's efficiency, the offset oil production attributable to it
%   per unit of water it injects, from the tracer partition of the late time
%   states, move water from inefficient injectors to efficient ones, and
%   repeat. Three rounds, each costing one coarse simulation, replace the
%   forty simulations of a blind search.
%
%   The total injection rate stays fixed at the reference value throughout,
%   so that every allocation injects the same water, and no rate is allowed
%   below twenty percent of the mean, so that no injector is shut in.
%
%   Nothing from the coarse evaluator or the diagnostics is reported: the
%   winning allocation and the reference are both re simulated on the full
%   123 step schedule with identical settings, and only that comparison is
%   saved to results/res_baseline_opt.mat.

here = fileparts(mfilename('fullpath'));
cd(here);

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat diagnostics
mrstVerbose('off');

tc = TestCase('egg_wo');
model  = tc.model;
state0 = tc.state0;
schedF = tc.schedule;
G    = model.G;
rock = model.rock;
W0 = schedF.control(1).W;
isProd = [W0.sign] < 0;
inj  = find(~isProd);
prod = find(isProd);
nInj = numel(inj);
Qtot = sum([W0(inj).val]);
day  = 86400;

dts = rampupTimesteps(sum(schedF.step.val), 120*day, 5);
schedC = schedF;
schedC.step.val = dts;
schedC.step.control = ones(numel(dts), 1);

pv  = model.operators.pv;
sw0 = state0.s(:, 1);
OOIP = sum(pv .* (1 - sw0));

t0 = tic;
fprintf('=== BASELINE BY FLOW DIAGNOSTICS ===\n');
fprintf('%d injectors, total rate fixed at %.4g m3/day\n', nInj, Qtot*day);

kappa = 0.5;          % damping of the reallocation update
floorFrac = 0.2;      % no injector below this fraction of the mean rate
nRounds = 3;

w = repmat(Qtot/nInj, nInj, 1);        % start at the reference allocation
best = struct('Np', -inf, 'w', w);
hist = struct('w', {{}}, 'e', {{}}, 'NpC', []);

for r = 1:nRounds
    tr = tic;
    [NpC, ws, states, Wc] = runCoarse(w);
    fprintf('[round %d] coarse Np %.6g m3  (%.1f min)\n', r, NpC, toc(tr)/60);
    if NpC > best.Np, best.Np = NpC; best.w = w; end

    e = injectorEfficiency(states, ws, Wc);
    fprintf('          efficiency per injector:'); fprintf(' %.3f', e); fprintf('\n');

    hist.w{end+1} = w; hist.e{end+1} = e; hist.NpC(end+1) = NpC; %#ok<AGROW>

    % Thiele Batycky move: water toward the efficient injectors, damped,
    % floored, renormalized to the fixed total
    scale = (e / mean(e)) .^ kappa;
    w = w .* scale;
    w = max(w, floorFrac * Qtot / nInj);
    w = w / sum(w) * Qtot;
    fprintf('          next allocation, m3/day: '); fprintf(' %.1f', w*day); fprintf('\n');
end

% the last update deserves its own evaluation before verification
tr = tic;
[NpC, ~, ~, ~] = runCoarse(w);
fprintf('[round %d] coarse Np %.6g m3  (%.1f min)\n', nRounds+1, NpC, toc(tr)/60);
hist.w{end+1} = w; hist.NpC(end+1) = NpC;
if NpC > best.Np, best.Np = NpC; best.w = w; end

fprintf('search done in %.1f min; verifying at full resolution\n', toc(t0)/60);

tv = tic;
NpRefFull = runFull(repmat(Qtot/nInj, nInj, 1));
NpOptFull = runFull(best.w);
fprintf('verification: two full runs in %.1f min\n', toc(tv)/60);

R = struct();
R.method = 'flow diagnostics reallocation, Thiele Batycky update';
R.kappa = kappa; R.floorFrac = floorFrac; R.nRounds = nRounds;
R.hist = hist;
R.wOpt_m3day = best.w * day;
R.wRef_m3day = repmat(Qtot/nInj, nInj, 1) * day;
R.NpRefFull = NpRefFull;
R.NpOptFull = NpOptFull;
R.gain = (NpOptFull - NpRefFull) / NpRefFull;
R.OOIP = OOIP;
R.RFref = NpRefFull / OOIP;
R.RFopt = NpOptFull / OOIP;
R.coarse_steps = numel(dts);
R.full_steps = numel(schedF.step.val);
R.nCoarseSims = nRounds + 1;
R.walltime_min = toc(t0) / 60;
save(fullfile(here, 'results', 'res_baseline_opt.mat'), '-v7', 'R');

fprintf('\nreference  Np %.6g m3, RF %.4f (full resolution)\n', NpRefFull, R.RFref);
fprintf('optimized  Np %.6g m3, RF %.4f (full resolution)\n', NpOptFull, R.RFopt);
fprintf('gain %.2f%% oil at the same injected budget\n', 100*R.gain);
fprintf('cost: %d coarse simulations plus 2 full, %.1f min wall\n', ...
        R.nCoarseSims, R.walltime_min);
fprintf('Saved: results/res_baseline_opt.mat\n');

% ======================================================================
    function [Np, ws, states, Wc] = runCoarse(wAlloc)
        Wc = W0;
        for ii = 1:nInj, Wc(inj(ii)).val = wAlloc(ii); end
        s2 = schedC;
        for c = 1:numel(s2.control), s2.control(c).W = Wc; end
        [ws, states] = simulateScheduleAD(state0, model, s2);
        Np = 0;
        for k = 1:numel(ws)
            Np = Np - sum([ws{k}(isProd).qOs]) * s2.step.val(k);
        end
    end

    function Np = runFull(wAlloc)
        Wc = W0;
        for ii = 1:nInj, Wc(inj(ii)).val = wAlloc(ii); end
        s2 = schedF;
        for c = 1:numel(s2.control), s2.control(c).W = Wc; end
        ws2 = simulateScheduleAD(state0, model, s2);
        Np = 0;
        for k = 1:numel(ws2)
            Np = Np - sum([ws2{k}(isProd).qOs]) * s2.step.val(k);
        end
    end

    function e = injectorEfficiency(states, ws, Wc)
        % Efficiency of injector i: the oil rate at the producers, weighted
        % by the fraction of each producer's inflow that carries injector
        % i's tracer, per unit of i's injection rate. Averaged over the
        % last three saved states so a single step's noise cannot steer
        % the reallocation.
        K = numel(states);
        pick = K-2:K;
        eAll = zeros(nInj, numel(pick));
        for a = 1:numel(pick)
            k = pick(a);
            D = computeTOFandTracer(states{k}, G, rock, 'wells', Wc);
            for ii = 1:nInj
                col = find(D.inj == inj(ii), 1);
                tr = D.itracer(:, col);
                num = 0;
                for pp = 1:numel(prod)
                    p = prod(pp);
                    cells = Wc(p).cells;
                    qperf = ws{k}(p).flux;
                    if size(qperf, 2) > 1, qperf = sum(qperf, 2); end
                    wgt = abs(qperf);
                    if sum(wgt) <= 0, continue; end
                    share = sum(wgt .* tr(cells)) / sum(wgt);
                    qo_p = -ws{k}(p).qOs;
                    num = num + share * qo_p;
                end
                eAll(ii, a) = num / Wc(inj(ii)).val;
            end
        end
        e = mean(eAll, 2);
        assert(all(isfinite(e)) && any(e > 0), ...
               'injectorEfficiency: degenerate efficiencies, check tracer inputs');
    end
end
