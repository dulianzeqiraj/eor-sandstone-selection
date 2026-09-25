function nls = get_nls()
%GET_NLS  The nonlinear solver every verification run uses.
%
%   Relaxation is always on, it is what carries the polymer fronts. CPR with
%   AMGCL is added when, and only when, probe_linsolver has certified it on
%   this machine by actually running it and saving the verdict; the choice
%   is therefore a measurement, never an assumption about installed
%   binaries.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
f = fullfile(root, 'results', 'res_linsolver.mat');
lsolve = [];
if exist(f, 'file')
    S = load(f);
    if isfield(S, 'V') && S.V.amgcl_ok
        try
            lsolve = AMGCL_CPRSolverAD('tolerance', 1e-4);
        catch
            lsolve = [];
        end
    end
end
if isempty(lsolve)
    nls = NonLinearSolver('useRelaxation', true);
else
    nls = NonLinearSolver('useRelaxation', true, 'LinearSolver', lsolve);
end
end
