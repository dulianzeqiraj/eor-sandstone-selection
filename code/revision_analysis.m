function revision_analysis()
%REVISION_ANALYSIS  Quantities of the revised paper computed from stored results.
%
%   No simulation is run. Every number below is read or derived from the
%   result files of the original runs, and saved to results/res_revision.mat
%   so that the revised text can be checked against it.
%
%   1. Design search on the Egg model: best value of the pattern search after
%      6, 7, 9, 12 and 13 calls, the random sample, and the differences
%      between the methods.
%   2. Design search on the SPE10 sector: the calls that improved the best
%      design (strict improvement), the distinct simulations, and the
%      differences at equal calls.
%   3. Injected volumes of the full resolution polymer designs.
%   4. Components of the incremental NPV of polymer in low salinity water,
%      water volumes, and the effect of ending the reference waterflood when
%      its discounted cash flow turns negative.
%   5. Day at which the average oil saturation of the reference waterflood
%      falls below 0.50.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
res = fullfile(here, 'results');
V = struct();

% ---- 1. Egg design search -------------------------------------------------
D = load(fullfile(res, 'res_direct.mat'));
Lh = load(fullfile(res, 'res_lhs.mat'));
B = load(fullfile(res, 'res_budget.mat')); B = B.R;
Jd = [D.trace.J]';
Ud = reshape([D.trace.u], 3, [])';
calls = [6 7 9 12 13];
V.egg.calls = calls;
V.egg.searchBest = arrayfun(@(n) max(Jd(1:n)), calls);
V.egg.nDistinct = size(unique(round(Ud, 10), 'rows'), 1);
[V.egg.sampleBest, ib] = max(Lh.Y);
V.egg.sampleBestDesign = Lh.X(ib, :);
V.egg.sampleMin = min(Lh.Y);
V.egg.sampleSpread_pct = 100 * (max(Lh.Y) - min(Lh.Y)) / median(Lh.Y);
V.egg.sample_vs_search13_pct = 100 * (max(Lh.Y) - max(Jd)) / max(Jd);
V.egg.proxyBest = B.Jproxy(1);
V.egg.proxyLead_pct = 100 * (B.Jproxy(1) - V.egg.searchBest) ./ V.egg.searchBest;
V.egg.surr = B.Jsurr;
V.egg.surr_vs_proxy12_pct = 100 * (B.Jsurr(3) - B.Jproxy(3)) / B.Jproxy(3);
V.egg.search_vs_surr9_pct = 100 * (B.Jdirect(2) - B.Jsurr(2)) / B.Jsurr(2);
% start volume at the central slug and concentration
isC = abs(Ud(:,1) - 1.4) < 1e-9 & abs(Ud(:,2) - 0.5625) < 1e-9;
[st, io] = sort(Ud(isC, 3), 'descend'); Jc = Jd(isC);
V.egg.centralStart = st'; V.egg.centralJ = Jc(io)';
fprintf('=== EGG DESIGN SEARCH ===\n');
fprintf('search best after %s calls: %s MUSD\n', mat2str(calls), mat2str(round(V.egg.searchBest/1e6, 3)));
fprintf('distinct designs in 13 calls: %d\n', V.egg.nDistinct);
fprintf('sample: best %.3f, min %.3f MUSD, spread %.2f%% of median; best minus search(13) %.4f%%\n', ...
        V.egg.sampleBest/1e6, V.egg.sampleMin/1e6, V.egg.sampleSpread_pct, V.egg.sample_vs_search13_pct);
fprintf('proxy lead over search at those calls: %s %%\n', mat2str(round(V.egg.proxyLead_pct, 2)));
fprintf('surrogate vs proxy at 12: %.3f%%; search vs surrogate at 9: %.3f%%\n', ...
        V.egg.surr_vs_proxy12_pct, V.egg.search_vs_surr9_pct);
fprintf('central slug and concentration, start %s PV: %s MUSD\n', ...
        mat2str(V.egg.centralStart), mat2str(round(V.egg.centralJ/1e6, 2)));

% ---- 2. SPE10 design search -----------------------------------------------
Ds = load(fullfile(res, 'res_spe10_direct.mat'));
Ls = load(fullfile(res, 'res_spe10_lhs.mat'));
Js = [Ds.trace.J]';
Us = reshape([Ds.trace.u], 3, [])';
names = {'slug', 'concentration', 'start'};
best = -Inf; ub = []; mv = struct('call', {}, 'variable', {});
for k = 1:numel(Js)
    if Js(k) > best                       % strict improvement only
        if ~isempty(ub)
            ch = find(abs(Us(k,:) - ub) > 1e-12);
            for c = ch, mv(end+1) = struct('call', k, 'variable', names{c}); end %#ok<AGROW>
        end
        best = Js(k); ub = Us(k,:);
    end
end
V.spe10.moves = mv;
V.spe10.nDistinctValues = numel(unique(Js));
V.spe10.sampleBest = max(Ls.Y);
V.spe10.sampleSpread_pct = 100 * (max(Ls.Y) - min(Ls.Y)) / median(Ls.Y);
cs = [6 10 13 20];
V.spe10.calls = cs;
V.spe10.searchBest = arrayfun(@(n) max(Js(1:n)), cs);
V.spe10.lead_pct = 100 * (V.spe10.searchBest - max(Ls.Y)) / max(Ls.Y);
V.spe10.bestDesign = Ds.best.u;
fprintf('\n=== SPE10 DESIGN SEARCH ===\n');
for i = 1:numel(mv), fprintf('improvement at call %d through %s\n', mv(i).call, mv(i).variable); end
fprintf('distinct NPV values in 20 calls: %d\n', V.spe10.nDistinctValues);
fprintf('sample best %.4f MUSD, spread %.2f%% of median\n', V.spe10.sampleBest/1e6, V.spe10.sampleSpread_pct);
fprintf('search best after %s calls: %s MUSD, lead %s %%\n', mat2str(cs), ...
        mat2str(round(V.spe10.searchBest/1e6, 4)), mat2str(round(V.spe10.lead_pct, 2)));

% ---- 3. injected volumes of the polymer designs ---------------------------
Bl = load(fullfile(res, 'res_baseline.mat')); Bl = Bl.R;
P1 = load(fullfile(res, 'res_polymer.mat')); P1 = P1.R;
P3 = load(fullfile(res, 'res_npv_polymer.mat')); P3 = P3.R;
VD = load(fullfile(res, 'verified_designs.mat')); VD = VD.VD;
PV = Bl.PV;
V.poly.nominalPV = [P1.slugPV, VD(1).slugPV, P3.slugPV];
V.poly.conc = [P1.P.c_inj, VD(1).c_inj, P3.c_inj];
V.poly.mass_t = [P1.mInj_kg, VD(1).poly_kg, P3.poly_kg] / 1e3;
V.poly.injectedPV = (V.poly.mass_t * 1e3 ./ V.poly.conc) / PV;
V.poly.ratio = V.poly.injectedPV ./ V.poly.nominalPV;
V.poly.dRF_pct = 100 * [P1.dRF, VD(1).dNp / P1.OOIP, P3.dNp_vs_null / P1.OOIP];
V.poly.dNPV_MUSD = [NaN, VD(1).dNPV, P3.dNPV] / 1e6;
V.horizonPV = sum(Bl.qWinj .* Bl.dt) / PV;
fprintf('\n=== POLYMER DESIGNS, FULL RESOLUTION ===\n');
fprintf('nominal PV %s | injected PV %s | ratio %s | mass t %s\n', mat2str(V.poly.nominalPV), ...
        mat2str(round(V.poly.injectedPV, 3)), mat2str(round(V.poly.ratio, 3)), mat2str(round(V.poly.mass_t)));
fprintf('waterflood injects %.3f PV over the horizon\n', V.horizonPV);

% ---- 4. combination: NPV components and water volumes ---------------------
Lw = load(fullfile(res, 'res_lowsal.mat')); Lw = Lw.R;
C = load(fullfile(res, 'res_combo.mat')); C = C.R;
E = economics_deck();
tE = cumsum(C.dt);
[~, pn] = npv_from_rates(tE, Lw.qoNull, Lw.qwiNull, Lw.qwNull, zeros(size(tE)), E);
[~, pc] = npv_from_rates(tE, C.qo, C.qwi, C.qw, zeros(size(tE)), E);
V.combo.revenue = (pc.revenue - pn.revenue) / 1e6;
V.combo.injWater = (pn.water_inj - pc.water_inj) / 1e6;
V.combo.prodWater = (pn.water_prod - pc.water_prod) / 1e6;
V.combo.polymer = -C.polyBill / 1e6;
V.combo.premium = -C.premium_MUSD;
V.combo.total = V.combo.revenue + V.combo.injWater + V.combo.prodWater + V.combo.polymer + V.combo.premium;
V.combo.dNPV = C.dNPV / 1e6;
V.combo.waterShare_pct = 100 * (V.combo.injWater + V.combo.prodWater) / V.combo.dNPV;
V.combo.winj = sum(C.qwi .* C.dt); V.combo.winjNull = sum(Lw.qwiNull .* Lw.dt);
V.combo.wprod = sum(C.qw .* C.dt); V.combo.wprodNull = sum(Lw.qwNull .* Lw.dt);
V.combo.lessInj_pct = 100 * (1 - V.combo.winj / V.combo.winjNull);
V.combo.lessProd_pct = 100 * (1 - V.combo.wprod / V.combo.wprodNull);
V.combo.injectedPV = V.combo.winj / PV;
V.combo.mass_t = C.poly_kg / 1e3;
V.combo.sumSeparate_dNPV = (P3.dNPV + Lw.dNPV) / 1e6;
V.combo.sumSeparate_dRF_pct = 100 * (P3.dNp_vs_null / P1.OOIP + Lw.dRF);
V.combo.excess_dNPV = V.combo.dNPV - V.combo.sumSeparate_dNPV;
V.combo.premiumSaved = Lw.premium_MUSD - C.premium_MUSD;
yr = 365.25 * 86400;
disc = exp(-E.disc_yr * (tE - C.dt/2) / yr);
cf = (E.oil_usd_m3 * Lw.qoNull - E.winj_usd_m3 * Lw.qwiNull - E.wprod_usd_m3 * Lw.qwNull) .* Lw.dt .* disc;
[mx, im] = max(cumsum(cf));
V.limit.day = tE(im) / 86400;
V.limit.gain_MUSD = (mx - sum(cf)) / 1e6;
V.limit.dNPV_combo = (C.npvC - mx) / 1e6;
fprintf('\n=== POLYMER IN LOW SALINITY WATER ===\n');
fprintf('components MUSD: revenue %+.3f, injection water %+.3f, produced water %+.3f, polymer %+.3f, desalination %+.3f, total %+.3f (stored %+.3f)\n', ...
        V.combo.revenue, V.combo.injWater, V.combo.prodWater, V.combo.polymer, V.combo.premium, V.combo.total, V.combo.dNPV);
fprintf('water share %.1f%%; injected %.4e against %.4e m3 (%.2f%% less, %.3f PV); produced %.2f%% less\n', ...
        V.combo.waterShare_pct, V.combo.winj, V.combo.winjNull, V.combo.lessInj_pct, V.combo.injectedPV, V.combo.lessProd_pct);
fprintf('sum of separate increments %.3f MUSD and %.3f%% OOIP; excess %.3f MUSD; desalination saved %.3f MUSD\n', ...
        V.combo.sumSeparate_dNPV, V.combo.sumSeparate_dRF_pct, V.combo.excess_dNPV, V.combo.premiumSaved);
fprintf('reference ended at day %.0f: its NPV rises by %.4f MUSD, increment becomes %.3f MUSD\n', ...
        V.limit.day, V.limit.gain_MUSD, V.limit.dNPV_combo);

% ---- 5. average oil saturation of the reference waterflood ----------------
So = (Bl.OOIP - cumsum(Bl.qOprod .* Bl.dt)) / PV;
i50 = find(So < 0.50, 1, 'first');
tB = cumsum(Bl.dt) / 86400;
V.ref.day_So_below_050 = tB(i50);
V.ref.So_end = So(end);
fprintf('\naverage oil saturation of the reference below 0.50 from day %.0f; %.3f at the end\n', ...
        V.ref.day_So_below_050, V.ref.So_end);

save(fullfile(res, 'res_revision.mat'), '-v7', 'V');
fprintf('Saved: results/res_revision.mat\n');
end
