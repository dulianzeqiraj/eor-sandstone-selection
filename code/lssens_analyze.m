function lssens_analyze()
%LSSENS_ANALYZE  Collect the low salinity sensitivity cases into one table.
%
%   Reads results/res_lssens_0.mat to res_lssens_8.mat, written by
%   run_lowsal_sens.m, and measures every case against case 0, the run of
%   the same model class with formation water injected. Saves
%   results/res_lowsal_sens.mat and prints the table of the paper.
%
%   Cases 0 and 1 repeat, in the MATLAB release of the sensitivity study,
%   the two runs stored in res_lowsal.mat; the relative differences are
%   printed and stored, so that the effect of the release is on record.

here = fileparts(mfilename('fullpath'));
cd(here);
res = fullfile(here, 'results');

L0 = load(fullfile(res, 'res_lssens_0.mat')); ref = L0.R;
old = load(fullfile(res, 'res_lowsal.mat')); old = old.R;

T = struct('k', {}, 'name', {}, 'dSor', {}, 'fwEnd', {}, 'cTh', {}, ...
           'tStart_day', {}, 'Np', {}, 'dNp', {}, 'dRF_pct', {}, ...
           'dNPV_MUSD', {}, 'premium_MUSD', {}, 'walltime_min', {});
fprintf('=== LOW SALINITY SENSITIVITY, FULL RESOLUTION, BASE REALIZATION ===\n');
fprintf('reference of the class: Np %.3f m3, NPV %.4f MUSD (%s)\n', ...
        ref.Np, ref.npv/1e6, ref.matlab);
fprintf('%-2s %-20s %-6s %-6s %-5s %-6s %-10s %-9s %-9s %-8s\n', 'k', 'case', ...
        'dSor', 'factor', 'cTh', 'start', 'dNp m3', 'dRF %', 'dNPV MUSD', 'premium');
for k = 1:8
    f = fullfile(res, sprintf('res_lssens_%d.mat', k));
    if ~exist(f, 'file'), fprintf('%d missing\n', k); continue; end
    L = load(f); R = L.R;
    assert(isequal(R.dt, ref.dt), 'lssens_analyze: schedules differ');
    t = struct('k', k, 'name', R.name, 'dSor', R.P.dSor, 'fwEnd', R.P.fwEnd, ...
               'cTh', R.P.cTh, 'tStart_day', R.tStart_day, 'Np', R.Np, ...
               'dNp', R.Np - ref.Np, 'dRF_pct', 100 * (R.Np - ref.Np) / ref.OOIP, ...
               'dNPV_MUSD', (R.npv - ref.npv) / 1e6, ...
               'premium_MUSD', R.premium_MUSD, 'walltime_min', R.walltime_min);
    T(end+1) = t; %#ok<AGROW>
    fprintf('%-2d %-20s %-6.3f %-6.2f %-5g %-6.0f %-10.1f %-9.4f %-9.4f %-8.4f\n', ...
            k, t.name, t.dSor, t.fwEnd, t.cTh, t.tStart_day, t.dNp, ...
            t.dRF_pct, t.dNPV_MUSD, t.premium_MUSD);
end

S = struct();
S.cases = T;
S.ref = struct('Np', ref.Np, 'npv', ref.npv, 'OOIP', ref.OOIP, ...
               'matlab', ref.matlab, 'walltime_min', ref.walltime_min);
S.relRef_vs_stored = abs(ref.Np - old.NpNull) / old.NpNull;
i1 = find([T.k] == 1, 1);
if ~isempty(i1)
    S.relBase_vs_stored = abs(T(i1).Np - old.NpLS) / old.NpLS;
    S.dRF_base_stored_pct = 100 * old.dRF;
    fprintf('\nrelease check: reference %.3e, base case %.3e (relative difference in Np from res_lowsal.mat)\n', ...
            S.relRef_vs_stored, S.relBase_vs_stored);
    fprintf('base increment here %.4f%% OOIP, stored %.4f%% OOIP\n', ...
            T(i1).dRF_pct, S.dRF_base_stored_pct);
end

% Quantities quoted in the text of the paper, kept with the table so that
% each can be traced: the two slopes, the fraction of injected water at
% which the effect begins in case 7, and the state of the reference flood
% when the late injection of case 8 begins.
g = @(kk) T(find([T.k] == kk, 1));
if numel(T) == 8
    S.slope_dSor_pct_per_001 = (g(3).dRF_pct - g(6).dRF_pct) / 7.5;
    S.slope_factor_pct_per_01 = (g(4).dRF_pct - g(5).dRF_pct) / 2;
    S.fracInjected_at_cTh = (L0.R.P.cHS - g(7).cTh) / (L0.R.P.cHS - L0.R.P.cLS);
    L8 = load(fullfile(res, 'res_lssens_8.mat')); R8 = L8.R;
    i8 = find(R8.isLS, 1);
    V = load(fullfile(res, 'res_revision.mat')); V = V.V;
    winjRef = sum(abs(ref.qwi(:)) .* ref.dt(:));
    S.late.firstStep = i8;
    S.late.day = sum(ref.dt(1:i8-1)) / 86400;
    S.late.pvBefore = sum(abs(ref.qwi(1:i8-1)) .* ref.dt(1:i8-1)) / winjRef * V.horizonPV;
    S.late.wctRef = abs(ref.qw(i8)) / (abs(ref.qw(i8)) + abs(ref.qo(i8)));
    S.late.RFref = sum(abs(ref.qo(1:i8-1)) .* ref.dt(1:i8-1)) / ref.OOIP;
    S.late.ratio_to_base = g(8).dRF_pct / g(1).dRF_pct;
    fprintf('slopes: %.4f %% OOIP per 0.01 of dSor, %.4f %% OOIP per 0.1 of the factor\n', ...
            S.slope_dSor_pct_per_001, S.slope_factor_pct_per_01);
    fprintf('case 7: effect begins at %.4f of injected water in the brine\n', S.fracInjected_at_cTh);
    fprintf('case 8: starts day %.0f, %.4f PV injected before, reference water cut %.4f, RF %.4f, ratio to base %.4f\n', ...
            S.late.day, S.late.pvBefore, S.late.wctRef, S.late.RFref, S.late.ratio_to_base);
end
save(fullfile(res, 'res_lowsal_sens.mat'), '-v7', 'S');
fprintf('Saved: results/res_lowsal_sens.mat\n');
end
