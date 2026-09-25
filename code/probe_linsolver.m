function probe_linsolver()
%PROBE_LINSOLVER  Can the verification runs themselves be made faster?
%
%   The proxy makes the search free, but zero fabrication keeps one full
%   resolution run per reported number, and that run currently costs eleven
%   to twenty five minutes. Most of it is linear solves. This probe times
%   the same eight step schedule under the default direct solver and under
%   CPR with AMGCL from the linearsolvers module, and prints the ratio. If
%   AMGCL's binaries work on this machine, every verification run shrinks by
%   the printed factor at identical convergence tolerances, which is what
%   pulls the last mile toward the five minute envelope.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

run(fullfile(mrst_root(), 'startup.m'));
mrstModule add test-suite ad-core ad-blackoil ad-props deckformat linearsolvers
mrstVerbose('off');

tc = TestCase('egg_wo');
day = 86400;
dts = rampupTimesteps(240*day, 60*day, 4);
sched = tc.schedule;
sched.step.val = dts;
sched.step.control = ones(numel(dts), 1);

fprintf('=== LINEAR SOLVER TIMING, EIGHT STEPS ===\n');
progress_write('sonda e zgjidhesit linear', 5, 'zgjidhesi direkt');

V = struct('tDirect', NaN, 'tAMG', NaN, 'tGMRES', NaN, 'amgcl_ok', false);

t1 = tic;
simulateScheduleAD(tc.state0, tc.model, sched);
V.tDirect = toc(t1);
fprintf('default direct solver: %.1f s\n', V.tDirect);
progress_write('sonda e zgjidhesit linear', 45, ...
               sprintf('direkt %.0f s; provoj AMGCL', V.tDirect));

try
    lsolve = AMGCL_CPRSolverAD('tolerance', 1e-4);
    nls = NonLinearSolver('LinearSolver', lsolve);
    t2 = tic;
    simulateScheduleAD(tc.state0, tc.model, sched, 'NonLinearSolver', nls);
    V.tAMG = toc(t2);
    V.amgcl_ok = true;
    fprintf('CPR with AMGCL:        %.1f s\n', V.tAMG);
    fprintf('speedup factor %.2f; a full 123 step run projects to %.1f min\n', ...
            V.tDirect/V.tAMG, 11.3 * V.tAMG / V.tDirect);
catch ME
    fprintf('AMGCL not usable here: %s\n', ME.message);
    try
        lsolve = GMRES_ILUSolverAD();
        nls = NonLinearSolver('LinearSolver', lsolve);
        t3 = tic;
        simulateScheduleAD(tc.state0, tc.model, sched, 'NonLinearSolver', nls);
        V.tGMRES = toc(t3);
        fprintf('GMRES ILU:             %.1f s (factor %.2f)\n', V.tGMRES, V.tDirect/V.tGMRES);
    catch ME2
        fprintf('GMRES ILU also failed: %s\n', ME2.message);
    end
end

save(fullfile(here, 'results', 'res_linsolver.mat'), '-v7', 'V');
fprintf('verdict saved: results/res_linsolver.mat\n');
progress_write('sonda e zgjidhesit linear', 100, ...
               sprintf('AMGCL %s', tern(V.amgcl_ok, 'OK', 'jo')));
end

function s = tern(c, a, b)
if c, s = a; else, s = b; end
end
