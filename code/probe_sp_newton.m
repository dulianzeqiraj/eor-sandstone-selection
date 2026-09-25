function probe_sp_newton()
%PROBE_SP_NEWTON  Walk the failing Newton loop by hand and watch it break.
%
%   Three converging steps, then the fourth stepped manually through
%   model.stepFunction, printing after every iteration the ranges of the
%   state, water saturation, pressure, both concentrations, and the
%   finiteness of the assembled equations. The first iterate that goes
%   non finite is caught with its full range picture, which names the
%   function that cannot digest a non physical iterate.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

[model, state0p, W0, isProd, inj, cp_inj, cs_inj] = sp_build(); %#ok<ASGLU>
day = 86400;

Wp = W0;
for i = 1:numel(Wp), Wp(i).cp = 0; Wp(i).cs = 0; end
for i = inj(:)', Wp(i).cp = cp_inj; Wp(i).cs = cs_inj; end
dts = rampupTimesteps(240*day, 60*day, 4);
sched = struct();
sched.control = struct('W', Wp);
sched.step.val = dts(1:3);
sched.step.control = ones(3, 1);

nls = NonLinearSolver('useRelaxation', true);
progress_write('Njutoni dorazi', 15, '3 hapat e shendoshe');
[~, states] = simulateScheduleAD(state0p, model, sched, 'NonLinearSolver', nls);
s0 = states{end};

forces = model.getValidDrivingForces();
forces.W = sched.control(1).W;
model = model.validateModel(forces);
s0 = model.validateState(s0);

lsolve = BackslashSolverAD();
dt = dts(4);
state = s0;
nc = model.G.cells.num;
fprintf('\n=== manual Newton on the failing step, dt %.3g days ===\n', dt/day);
for it = 1:12
    progress_write('Njutoni dorazi', 15 + 6*it, sprintf('iterimi %d', it));

    % assemble the system at THIS iterate and inspect the matrix itself
    try
        pr = model.getEquations(s0, state, dt, forces, 'iteration', it);
        pr = pr.assembleSystem();
        A = pr.A; b = pr.b;
        rn = sqrt(sum(A.^2, 2));
        ref = median(full(rn(rn > 0)));
        dead = find(rn < 1e-10 * ref);
        badA = nnz(~isfinite(nonzeros(A)));
        badB = nnz(~isfinite(b));
        eqsz = cellfun(@(x) numel(value(x)), pr.equations);
        off = [0; cumsum(eqsz(:))];
        fprintf('[it %2d] matrix %dx%d, nonfinite A %d, b %d, dead rows %d\n', ...
                it, size(A,1), size(A,2), badA, badB, numel(dead));
        if ~isempty(dead)
            show = dead(1:min(8, numel(dead)));
            for r = show(:)'
                blk = find(r > off, 1, 'last');
                loc = r - off(blk);
                if loc <= nc
                    fprintf(['   dead row %d: eq %-12s cell %-6d ' ...
                             'sW %.4f cp %.3g cs %.3g\n'], r, eqName(pr, blk), ...
                            loc, value(state.s(loc,1)), value(state.cp(loc)), ...
                            value(state.cs(loc)));
                else
                    fprintf('   dead row %d: eq %-12s local index %d (well block)\n', ...
                            r, eqName(pr, blk), loc);
                end
            end
            fprintf('  ^^ the dead rows above are the singularity, stopping\n');
            break
        end
        % structural singularity leaves no dead rows; the null vector of the
        % smallest singular value names the dependent combination instead
        if it == 2
            fprintf('   null vector analysis of the iteration 2 matrix:\n');
            try
                [~, S2, V2] = svds(A, 2, 'smallest');
                sv = diag(S2);
                fprintf('   two smallest singular values: %.3g, %.3g\n', ...
                        min(sv), max(sv));
                v = V2(:, end);   % direction of the smallest
                [vs, ix] = sort(abs(v), 'descend');
                for a = 1:8
                    r = ix(a);
                    blk = find(r > off, 1, 'last');
                    loc = r - off(blk);
                    if loc <= nc
                        fprintf(['   null comp %.3f: var block %-12s cell %-6d ' ...
                                 'sW %.4f cp %.3g cs %.3g\n'], vs(a), ...
                                eqName(pr, blk), loc, value(state.s(loc,1)), ...
                                value(state.cp(loc)), value(state.cs(loc)));
                    else
                        fprintf('   null comp %.3f: var block %-12s local %d (wells)\n', ...
                                vs(a), eqName(pr, blk), loc);
                    end
                end
            catch ME
                fprintf('   svds failed: %s\n', strtok(ME.message, char(10)));
            end
        end
    catch ME
        fprintf('[it %2d] assembly/inspection failed: %s\n', it, strtok(ME.message, char(10)));
    end

    try
        [state, report] = model.stepFunction(state, s0, dt, forces, ...
                                             lsolve, nls, it);
    catch ME
        fprintf('[it %2d] stepFunction THREW: %s\n', it, strtok(ME.message, char(10)));
        break
    end
    state = model.reduceState(state, true);   % strip AD and caches between calls
    pw = [min(value(state.pressure)), max(value(state.pressure))];
    sw = [min(value(state.s(:,1))), max(value(state.s(:,1)))];
    cpv = [min(value(state.cp)), max(value(state.cp))];
    csv = [min(value(state.cs)), max(value(state.cs))];
    badState = nnz(~isfinite(value(state.pressure))) + ...
               nnz(~isfinite(value(state.s))) + ...
               nnz(~isfinite(value(state.cp))) + nnz(~isfinite(value(state.cs)));
    fprintf(['[it %2d] conv %d | p [%.4g, %.4g] bar | sW [%.4g, %.4g] | ' ...
             'cp [%.4g, %.4g] | cs [%.4g, %.4g] | nonfinite %d\n'], ...
            it, report.Converged, pw/1e5, sw, cpv, csv, badState);
    if badState > 0
        fprintf('  ^^ the state went non finite AFTER the solve at iteration %d\n', it);
        break
    end
    if report.Converged, fprintf('converged at iteration %d\n', it); break; end
end
progress_write('Njutoni dorazi', 100, 'shih raportin');
fprintf('\ndone\n');

    function s = eqName(problem, i)
        s = sprintf('eq%d', i);
        for cand = {'equationNames', 'names'}
            try
                v = problem.(cand{1});
                if numel(v) >= i, s = v{i}; return; end
            catch
            end
        end
    end
end
