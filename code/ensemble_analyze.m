function ensemble_analyze()
%ENSEMBLE_ANALYZE  Collect the member results into the protocol's bands.
%
%   Reads every results/res_ens_r*.mat plus the base realization's stored
%   results, and prints the band table the manuscript's Section 9.5 owes:
%   minimum, median and maximum of the low salinity and combination
%   increments across members, with the base realization marked. Saves
%   res_ensemble.mat for the verifier claims that will be registered once
%   these numbers enter the text. Prints, never writes into the manuscript.

here = fileparts(mfilename('fullpath'));
cd(here);

d = dir(fullfile(here, 'results', 'res_ens_r*.mat'));
assert(~isempty(d), 'ensemble_analyze: no res_ens_r*.mat yet; run run_ensemble first');

n = numel(d);
reals = zeros(n,1);
dRF_LS = zeros(n,1); dNPV_LS = zeros(n,1);
dRF_C  = zeros(n,1); dNPV_C  = zeros(n,1);
wt = zeros(n,1);
npvNullM = zeros(n,1); npvCM = zeros(n,1); NpNullM = zeros(n,1);
winjM = nan(n,3); wprodM = nan(n,3);   % [null ls combo]; members before 13 Aug lack them
for i = 1:n
    S = load(fullfile(d(i).folder, d(i).name));
    reals(i)   = S.R.realization;
    dRF_LS(i)  = S.R.dRF_LS;    dNPV_LS(i) = S.R.dNPV_LS;
    dRF_C(i)   = S.R.dRF_combo; dNPV_C(i)  = S.R.dNPV_combo;
    wt(i)      = S.R.walltime_min;
    npvNullM(i) = S.R.npvNull; npvCM(i) = S.R.npvC; NpNullM(i) = S.R.NpNull;
    if isfield(S.R, 'winj'), winjM(i,:) = S.R.winj; wprodM(i,:) = S.R.wprod; end
end
[reals, ix] = sort(reals);
dRF_LS = dRF_LS(ix); dNPV_LS = dNPV_LS(ix);
dRF_C = dRF_C(ix);   dNPV_C = dNPV_C(ix);
wt = wt(ix); npvNullM = npvNullM(ix); npvCM = npvCM(ix); NpNullM = NpNullM(ix);
winjM = winjM(ix,:); wprodM = wprodM(ix,:);

% the base realization, from the stored verified runs, for the same quantities
L = load(fullfile(here, 'results', 'res_lowsal.mat'));
C = load(fullfile(here, 'results', 'res_combo.mat'));
base = [100*L.R.dRF, L.R.dNPV/1e6, 100*C.R.dRF, C.R.dNPV/1e6];

fprintf('=== ENSEMBLE BANDS, %d members ===\n', n);
fprintf('%-14s %10s %10s %10s %10s\n', 'realization', 'dRF_LS %', 'dNPV_LS M', 'dRF_C %', 'dNPV_C M');
for i = 1:n
    fprintf('r%-13d %10.3f %10.3f %10.3f %10.3f\n', reals(i), ...
            100*dRF_LS(i), dNPV_LS(i)/1e6, 100*dRF_C(i), dNPV_C(i)/1e6);
end
fprintf('%-14s %10.3f %10.3f %10.3f %10.3f   (stored verified runs)\n', 'base', base);
q = @(x) [min(x), median(x), max(x)];
bLS  = q(100*dRF_LS); bLSn = q(dNPV_LS/1e6);
bC   = q(100*dRF_C);  bCn  = q(dNPV_C/1e6);
fprintf('\nband  dRF_LS %%   : min %.3f  med %.3f  max %.3f\n', bLS);
fprintf('band  dNPV_LS M  : min %.3f  med %.3f  max %.3f\n', bLSn);
fprintf('band  dRF_C %%    : min %.3f  med %.3f  max %.3f\n', bC);
fprintf('band  dNPV_C M   : min %.3f  med %.3f  max %.3f\n', bCn);
nPos = nnz(dNPV_C > dNPV_LS);
fprintf('ordering: combo beats low salinity alone in %d of %d members\n', nPos, n);
fprintf('total member wall clock %.1f h\n', sum(wt)/60);

R = struct();
R.reals = reals;
R.dRF_LS = dRF_LS; R.dNPV_LS = dNPV_LS;
R.dRF_combo = dRF_C; R.dNPV_combo = dNPV_C;
R.base = base;
R.nMembers = n;
R.nComboBeatsLS = nPos;
R.walltime_min = wt; R.walltime_total_h = sum(wt)/60;
R.npvNull = npvNullM; R.npvC = npvCM; R.NpNull = NpNullM;
R.winj = winjM; R.wprod = wprodM;
save(fullfile(here, 'results', 'res_ensemble.mat'), '-v7', 'R');
fprintf('Saved: results/res_ensemble.mat\n');
end
