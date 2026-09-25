function probe_sp_nan()
%PROBE_SP_NAN  Find exactly where the non finite values are born.
%
%   Runs the three steps that converge, then, on the converged state,
%   evaluates the model's property functions one by one and the residual
%   equations of the failing fourth step, printing the finiteness of each.
%   The first property or equation that carries a NaN or an Inf names the
%   defect; no further guessing after that.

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
progress_write('gjuetia e NaN', 20, '3 hapat e shendoshe');
fprintf('=== running the three converging steps ===\n');
[~, states] = simulateScheduleAD(state0p, model, sched, 'NonLinearSolver', nls);
sc = states{end};
fprintf('state after step 3: cp in [%.3g, %.3g], cs in [%.3g, %.3g]\n', ...
        min(sc.cp), max(sc.cp), min(sc.cs), max(sc.cs));

progress_write('gjuetia e NaN', 60, 'bateria me Jakobiane');
% the facility must know the wells before any state with well solutions can
% be validated or differentiated, exactly as simulateScheduleAD does it
forces = model.getValidDrivingForces();
forces.W = sched.control(1).W;
model = model.validateModel(forces);

% the state with AD primary variables, so every property carries its
% Jacobian and a derivative NaN is as visible as a value NaN
scAD = model.validateState(sc);
scAD = model.getStateAD(scAD);

props = {'CapillaryNumber', 'RelativePermeability', 'Viscosity', ...
         'PolymerAdsorption', 'SurfactantAdsorption', ...
         'SurfactantViscMultiplier', 'PolymerEffViscMult', ...
         'Mobility', 'PhasePressures', 'Density', ...
         'ShrinkageFactors', 'PhaseFlux', 'ComponentTotalFlux'};
fprintf('\n=== battery on the converged state, VALUES AND JACOBIANS ===\n');
for i = 1:numel(props)
    nm = props{i};
    try
        v = model.getProps(scAD, nm);
        if ~iscell(v), v = {v}; end
        badV = 0; badJ = 0; tot = 0;
        for a = 1:numel(v)
            x = v{a};
            badV = badV + nnz(~isfinite(value(x)));
            tot = tot + numel(value(x));
            if isa(x, 'ADI')
                for j = 1:numel(x.jac)
                    J = x.jac{j};
                    if issparse(J)
                        badJ = badJ + nnz(~isfinite(nonzeros(J)));
                    else
                        badJ = badJ + nnz(~isfinite(J(:)));
                    end
                end
            end
        end
        tag = '';
        if badV > 0 || badJ > 0, tag = '  <<<<<<'; end
        fprintf('  %-30s values bad %-6d jacobian bad %-8d%s\n', nm, badV, badJ, tag);
    catch ME
        fprintf('  %-30s not evaluable: %s\n', nm, strtok(ME.message, char(10)));
    end
end

progress_write('gjuetia e NaN', 85, 'ekuacionet e linearizuara');
fprintf('\n=== linearized equations of the next step, wells included ===\n');
try
    % raw state in: getEquations initializes the AD itself, exactly as the
    % nonlinear solver does at iteration one of the failing step
    problem = model.getEquations(sc, sc, dts(4), forces, 'iteration', 1);
    for i = 1:numel(problem.equations)
        x = problem.equations{i};
        badV = nnz(~isfinite(value(x)));
        badJ = 0;
        if isa(x, 'ADI')
            for j = 1:numel(x.jac)
                J = x.jac{j};
                nf = nnz(~isfinite(nonzeros(J)));
                if nf > 0
                    fprintf('  eq %-12s jac block %d (%s): %d not finite  <<<<<<\n', ...
                            eqName(problem, i), j, blockName(problem, j), nf);
                end
                badJ = badJ + nf;
            end
        end
        fprintf('  eq %-14s: values bad %-5d jacobian bad %d\n', ...
                eqName(problem, i), badV, badJ);
    end
catch ME
    fprintf('equation assembly fails: %s\n', strtok(ME.message, char(10)));
end
progress_write('gjuetia e NaN', 100, 'shih raportin');
fprintf('\ndone; the lines marked <<<<<< name the defect and its variable block\n');

    function s = blockName(problem, j)
        s = '?';
        try
            if numel(problem.primaryVariables) >= j
                s = problem.primaryVariables{j};
            end
        catch
        end
    end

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
