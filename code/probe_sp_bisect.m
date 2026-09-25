function probe_sp_bisect()
%PROBE_SP_BISECT  Which species breaks the coupled step?
%
%   Three eight step smokes through the SAME generic model construction:
%   polymer alone, surfactant alone, and both. Whichever leg fails first
%   localizes the defect: a species leg failing alone points at that
%   species' wiring; both legs passing alone with the coupled leg failing
%   points at the coupling terms, the product of the two viscosity
%   multipliers being the first suspect.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

[model, state0p, W0, isProd, inj, cp_inj, cs_inj] = sp_build();
day = 86400;
dts = rampupTimesteps(240*day, 60*day, 4);
nls = NonLinearSolver('useRelaxation', true);

legs = {'polymer only', cp_inj, 0; ...
        'surfactant only', 0, cs_inj; ...
        'both', cp_inj, cs_inj};

for L = 1:size(legs, 1)
    nm = legs{L, 1}; cp = legs{L, 2}; cs = legs{L, 3};
    Wp = W0;
    for i = 1:numel(Wp), Wp(i).cp = 0; Wp(i).cs = 0; end
    for i = inj(:)', Wp(i).cp = cp; Wp(i).cs = cs; end
    sched = struct();
    sched.control = struct('W', Wp);
    sched.step.val = dts;
    sched.step.control = ones(numel(dts), 1);

    progress_write('bisektimi SP', 10 + 30*(L-1), nm);
    fprintf('\n===== LEG %d: %s (cp %.3g, cs %.3g) =====\n', L, nm, cp, cs);
    t0 = tic;
    try
        ws = simulateScheduleAD(state0p, model, sched, 'NonLinearSolver', nls);
        fprintf('LEG %d PASSED: %d steps in %.1f min\n', L, numel(ws), toc(t0)/60);
    catch ME
        fprintf('LEG %d FAILED after %.1f min: %s\n', L, toc(t0)/60, ...
                strtok(ME.message, char(10)));
    end
end
progress_write('bisektimi SP', 100, 'shih raportin');
fprintf('\nbisection done\n');
end
