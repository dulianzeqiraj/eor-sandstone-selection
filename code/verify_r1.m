function verify_r1()
%VERIFY_R1  Compare the numbers of the revised paper with the stored results.
%
%   Each row of the list pairs a phrase of the manuscript with the value
%   computed from results/*.mat. The phrase must occur in the manuscript,
%   and the last number in the phrase must agree with the computed value to
%   half a unit of its last printed digit. A second list holds statements
%   that are true or false (counts, orderings). A third list holds the rows
%   of the tables of the Supplementary Material as printed; every number in
%   a row is compared with its stored value.
%
%   The manuscript source is looked for in the R1_MD environment variable,
%   then in ../REVISION_R1/build/manuscript_R1.md, and the supplement source
%   in R1_SUPP, then in ../REVISION_R1/build/supplement_R1.md. Where they
%   are not present, as in the public repository, only the values are
%   checked.
%
%   Three controls must fail for the run to count: a wrong value, a wrong
%   value in a table row, and a phrase that is not in the text.

here = fileparts(mfilename('fullpath'));
cd(here);
res = fullfile(here, 'results');

md = getenv('R1_MD');
if isempty(md)
    md = fullfile(fileparts(here), 'REVISION_R1', 'build', 'manuscript_R1.md');
end
haveText = exist(md, 'file') == 2;
txt = '';
if haveText
    fid = fopen(md, 'r', 'n', 'UTF-8');
    txt = fread(fid, '*char')';
    fclose(fid);
    txt = strrep(txt, char(215), 'x');      % multiplication sign
else
    fprintf('No manuscript at %s: values only.\n\n', md);
end

ld = @(f) load(fullfile(res, f));
B  = ld('res_baseline_opt.mat');  B = B.R;
B0 = ld('res_baseline.mat');      B0 = B0.R;
P  = ld('res_polymer.mat');       P = P.R;
VD = ld('verified_designs.mat');  VD = VD.VD;
L  = ld('res_lowsal.mat');        L = L.R;
C  = ld('res_combo.mat');         C = C.R;
E  = ld('res_ensemble.mat');      E = E.R;
Bd = ld('res_budget.mat');        Bd = Bd.R;
DET = ld('res_determinism.mat');  DET = DET.R;
ALB = ld('res_amortize_lib.mat'); ALB = ALB.R;
CTX = ld('res_spe10_ctx.mat');
V  = ld('res_revision.mat');      V = V.V;
S  = ld('res_lowsal_sens.mat');   S = S.S;
O  = ld('res_screening.mat');     O = O.OUT;
Ec = C.E;
bbl = 0.158987;
OOIP = B0.OOIP;
T = S.cases;                       % k = 1..8 in order
LS = cell(1, 9);                   % the nine runs, case k in LS{k+1}
for k = 0:8, x = ld(sprintf('res_lssens_%d.mat', k)); LS{k+1} = x.R; end
% order of the methods in eor_catalog.m: 1 nitrogen, 2 hydrocarbon miscible,
% 3 carbon dioxide miscible, 4 immiscible gas, 5 polymer, 6 SP, 7 ASP,
% 8 low salinity, 9 steam, 10 combustion
S1 = O.cases(1).S; S2 = O.cases(2).S; S3 = O.cases(3).S;
ok6 = ~isnan(E.winj(:,1));
lessInj  = 100 * (1 - E.winj(ok6,3)  ./ E.winj(ok6,1));
lessProd = 100 * (1 - E.wprod(ok6,3) ./ E.wprod(ok6,1));

c = {};
% ---- models and inputs ---------------------------------------------------
c(end+1,:) = {'The base realization has 18,553', B0.ncell};
c(end+1,:) = {'a pore volume (PV) of 9.499x10^5^', B0.PV};
c(end+1,:) = {'an OOIP of 8.549x10^5^', OOIP};
c(end+1,:) = {'a target rate of 79.5', B.wRef_m3day(1)};
c(end+1,:) = {'for a total of 636', sum(B.wRef_m3day)};
c(end+1,:) = {'The time horizon is 3,600', B0.days};
c(end+1,:) = {'The full-resolution schedule has 123', B0.nstep};
c(end+1,:) = {'one nominal PV corresponds to 1,494', B0.PV / sum(B.wRef_m3day)};
c(end+1,:) = {'and has 33,000', CTX.nCells};
c(end+1,:) = {'The sector injects 1.32', CTX.injPV};
c(end+1,:) = {'The maximum concentration is 3.0', P.P.c_inj};
c(end+1,:) = {'the viscosity multiplier at that concentration is 20', P.P.muMult};
c(end+1,:) = {'The maximum adsorption is 50x10^-6^', P.P.adsMax};
c(end+1,:) = {'the rock density is 2,650', P.P.rhoRock};
c(end+1,:) = {'the inaccessible pore volume is 5', 100 * P.P.dps};
c(end+1,:) = {'the residual resistance factor is 1.3', P.P.rrf};
c(end+1,:) = {'with a residual oil saturation of 0.15', L.P.sorHS};
c(end+1,:) = {'The low-salinity curves have a residual oil saturation of 0.10', L.P.sorLS};
c(end+1,:) = {'and multiplied by 0.9', L.P.fwEnd};
c(end+1,:) = {'the high-salinity limit are at 35', L.P.cHS};
c(end+1,:) = {'the low-salinity limit are at 1.75', L.P.cLS};
c(end+1,:) = {'The combination injects polymer at 1.875', C.P.cinj_poly};
% ---- prices --------------------------------------------------------------
c(end+1,:) = {'| Oil price | USD 440.29', Ec.oil_usd_m3};
c(end+1,:) = {'| USD 440.29/m^3^ (USD 70', Ec.oil_usd_m3 * bbl};
c(end+1,:) = {'| Discount rate | 0.10', Ec.disc_yr};
c(end+1,:) = {'| Injection water | USD 3.14', Ec.winj_usd_m3};
c(end+1,:) = {'| USD 3.14/m^3^ (USD 0.50', Ec.winj_usd_m3 * bbl};
c(end+1,:) = {'| Produced-water handling | USD 9.43', Ec.wprod_usd_m3};
c(end+1,:) = {'| USD 9.43/m^3^ (USD 1.50', Ec.wprod_usd_m3 * bbl};
c(end+1,:) = {'| Polymer | USD 3.0', Ec.polymer_usd_kg};
c(end+1,:) = {'(low-salinity cases) | USD 1.26', Ec.lowsal_usd_m3};
c(end+1,:) = {'| USD 1.26/m^3^ (USD 0.20', Ec.lowsal_usd_m3 * bbl};
% ---- screening -----------------------------------------------------------
c(end+1,:) = {'The principal eigenvalue of the matrix is 7.140', O.lambda};
c(end+1,:) = {'the consistency ratio is 0.018', O.CR};
c(end+1,:) = {'Carbon dioxide miscible (1.00', S1(3)};
c(end+1,:) = {'low-salinity (1.00', S1(8)};
c(end+1,:) = {'immiscible gas (0.94', S1(4)};
c(end+1,:) = {'surfactant/polymer (0.77', S1(6)};
c(end+1,:) = {'hydrocarbon miscible (0.71', S1(2)};
c(end+1,:) = {'Polymer (0.94', S2(5)};
c(end+1,:) = {'low-salinity (0.88', S2(8)};
c(end+1,:) = {'in-situ combustion (0.45', S2(10)};
c(end+1,:) = {'Steam (1.00', S3(9)};
c(end+1,:) = {'all together (1,024', O.sens(1).nCorners};
c(end+1,:) = {'to above 93', O.sens(1).one(1).value};
c(end+1,:) = {'to more than 2,743', O.sens(1).one(2).value};
c(end+1,:) = {'to below 0.50', O.sens(2).one(1).value};
c(end+1,:) = {'the original shortlist of S2 was obtained in 384', O.sens(2).nBaseShortlist};
% ---- reference -----------------------------------------------------------
c(end+1,:) = {'The reference waterflood recovers 496,432', B.NpRefFull};
c(end+1,:) = {'a recovery factor of 0.5807', B.RFref};
c(end+1,:) = {'ends at a water cut of 97.5', 100 * B0.wct_end};
c(end+1,:) = {'changed the oil recovery by 0.02', 100 * B.gain};
c(end+1,:) = {'gave cumulative oil values that differ by 0.11', 100 * abs(B0.Np - B.NpRefFull) / B.NpRefFull};
c(end+1,:) = {'reproduced the reference to 5.7x10^-5^', 100 * P.relNull};
c(end+1,:) = {'it reproduced the reference to 0.096', 100 * L.relNull};
c(end+1,:) = {'the polymer criterion of Table 2, after 960', V.ref.day_So_below_050};
% ---- Table 5 -------------------------------------------------------------
c(end+1,:) = {'| Polymer, 3.0 kg/m^3^ | 0.5 | 0.29', V.poly.injectedPV(1)};
c(end+1,:) = {'| 0.5 | 0.29 | 820', P.mInj_kg / 1000};
c(end+1,:) = {'| 0.29 | 820 | 7.24', 100 * P.dRF};
c(end+1,:) = {'| Polymer, 1.5 kg/m^3^ | 1.2 | 0.83', V.poly.injectedPV(2)};
c(end+1,:) = {'| 1.2 | 0.83 | 1,188', VD(1).poly_kg / 1000};
c(end+1,:) = {'| 0.83 | 1,188 | 8.34', 100 * VD(1).dNp / OOIP};
c(end+1,:) = {'| 1,188 | 8.34 | 25.28', VD(1).dNPV / 1e6};
c(end+1,:) = {'| Polymer, 1.875 kg/m^3^ | 2.4 | 1.26', V.poly.injectedPV(3)};
c(end+1,:) = {'| 2.4 | 1.26 | 2,246', VD(2).poly_kg / 1000};
c(end+1,:) = {'| 1.26 | 2,246 | 9.31', 100 * VD(2).dNp / OOIP};
c(end+1,:) = {'| 2,246 | 9.31 | 27.17', VD(2).dNPV / 1e6};
c(end+1,:) = {'| Not applicable | 0 | 3.50', 100 * L.dRF};
c(end+1,:) = {'| 0 | 3.50 | 8.55', L.dNPV / 1e6};
c(end+1,:) = {'| Whole horizon | 1.37', V.combo.injectedPV};
c(end+1,:) = {'| Whole horizon | 1.37 | 2,432', C.poly_kg / 1000};
c(end+1,:) = {'| 1.37 | 2,432 | 12.90', 100 * C.dRF};
c(end+1,:) = {'| 2,432 | 12.90 | 36.66', C.dNPV / 1e6};
% ---- Section 5.3 ---------------------------------------------------------
c(end+1,:) = {'increased from 7.24 to 9.31% OOIP as the polymer mass increased from 820', P.mInj_kg / 1000};
c(end+1,:) = {'increased from 13.25', P.utility_kg_per_m3};
c(end+1,:) = {'increased from 13.25 to 16.67', VD(1).poly_kg / VD(1).dNp};
c(end+1,:) = {'to 16.67 and 28.22', VD(2).poly_kg / VD(2).dNp};
c(end+1,:) = {'the injected volume of polymer solution was 53', 100 * min(V.poly.ratio)};
c(end+1,:) = {'the injected volume of polymer solution was 53 to 69', 100 * max(V.poly.ratio)};
c(end+1,:) = {'gave an incremental recovery of 3.50% OOIP (29,923', L.dNp};
c(end+1,:) = {'and an incremental NPV of USD 8.55', L.dNPV / 1e6};
c(end+1,:) = {'after a desalination cost of USD 1.83', L.premium_MUSD};
c(end+1,:) = {'Polymer in low-salinity water gave 110,264', C.dNp};
c(end+1,:) = {'12.90% OOIP, a recovery factor of 0.7091', C.RFc};
c(end+1,:) = {'and of low-salinity waterflooding is 12.81', V.combo.sumSeparate_dRF_pct};
c(end+1,:) = {'is 12.81% OOIP and USD 35.72', V.combo.sumSeparate_dNPV};
c(end+1,:) = {'The combination exceeds this sum by 0.09', 100 * C.dRF - V.combo.sumSeparate_dRF_pct};
c(end+1,:) = {'by 0.09% OOIP and USD 0.93', V.combo.excess_dNPV};
c(end+1,:) = {'Of the difference in NPV, USD 0.73', V.combo.premiumSaved};
c(end+1,:) = {'The combination injected 1.30x10^6^', V.combo.winj};
c(end+1,:) = {'compared with 2.29x10^6^', V.combo.winjNull};
c(end+1,:) = {'which is 43.4', V.combo.lessInj_pct};
c(end+1,:) = {'and produced 61.5', V.combo.lessProd_pct};
c(end+1,:) = {'consists of USD 34.71', V.combo.revenue};
c(end+1,:) = {'USD 1.81 million of saved injection water', V.combo.injWater};
c(end+1,:) = {'of saved injection water, USD 6.18', V.combo.prodWater};
c(end+1,:) = {'a polymer cost of USD 4.95', -V.combo.polymer};
c(end+1,:) = {'and a desalination cost of USD 1.11', -V.combo.premium};
c(end+1,:) = {'Reduced water handling thus supplies USD 8.0', V.combo.injWater + V.combo.prodWater};
c(end+1,:) = {'supplies USD 8.0 million, or 22', V.combo.waterShare_pct};
% ---- Section 5.4 and Table 6 ---------------------------------------------
c(end+1,:) = {'| Base case | 0.05 | 0.9 | 3.50', T(1).dRF_pct};
c(end+1,:) = {'| Base case | 0.05 | 0.9 | 3.50 | 8.55', T(1).dNPV_MUSD};
c(end+1,:) = {'| Smaller reduction of residual oil | 0.025', T(2).dSor};
c(end+1,:) = {'| Smaller reduction of residual oil | 0.025 | 0.9 | 2.00', T(2).dRF_pct};
c(end+1,:) = {'| 0.025 | 0.9 | 2.00 | 4.29', T(2).dNPV_MUSD};
c(end+1,:) = {'| Larger reduction of residual oil | 0.075', T(3).dSor};
c(end+1,:) = {'| Larger reduction of residual oil | 0.075 | 0.9 | 4.98', T(3).dRF_pct};
c(end+1,:) = {'| 0.075 | 0.9 | 4.98 | 12.72', T(3).dNPV_MUSD};
c(end+1,:) = {'| No reduction of residual oil | 0', T(6).dSor};
c(end+1,:) = {'| No reduction of residual oil | 0 | 0.9 | 0.56', T(6).dRF_pct};
c(end+1,:) = {'| 0 | 0.9 | 0.56 | 0.19', T(6).dNPV_MUSD};
c(end+1,:) = {'| Stronger reduction of water curve | 0.05 | 0.8', T(4).fwEnd};
c(end+1,:) = {'| Stronger reduction of water curve | 0.05 | 0.8 | 4.11', T(4).dRF_pct};
c(end+1,:) = {'| 0.05 | 0.8 | 4.11 | 10.76', T(4).dNPV_MUSD};
c(end+1,:) = {'| No reduction of water curve | 0.05 | 1.0', T(5).fwEnd};
c(end+1,:) = {'| No reduction of water curve | 0.05 | 1.0 | 2.89', T(5).dRF_pct};
c(end+1,:) = {'| 0.05 | 1.0 | 2.89 | 6.40', T(5).dNPV_MUSD};
c(end+1,:) = {'| High-salinity curves kept down to 5', T(7).cTh};
c(end+1,:) = {'| High-salinity curves kept down to 5 kg/m^3^ | 0.05 | 0.9 | 2.74', T(7).dRF_pct};
c(end+1,:) = {'| 0.05 | 0.9 | 2.74 | 5.89', T(7).dNPV_MUSD};
c(end+1,:) = {'| Low-salinity injection from day 1,500', T(8).tStart_day};
c(end+1,:) = {'| Low-salinity injection from day 1,500 | 0.05 | 0.9 | 1.70', T(8).dRF_pct};
c(end+1,:) = {'| 0.05 | 0.9 | 1.70 | 2.43', T(8).dNPV_MUSD};
c(end+1,:) = {'or about 0.59', S.slope_dSor_pct_per_001};
c(end+1,:) = {'a smaller effect, about 0.61', S.slope_factor_pct_per_01};
c(end+1,:) = {'the reduction of residual oil alone gives 2.89', T(5).dRF_pct};
c(end+1,:) = {'the water-curve factor alone 0.56', T(6).dRF_pct};
c(end+1,:) = {'and both together 3.50', T(1).dRF_pct};
c(end+1,:) = {'With the water-curve factor alone the incremental NPV is USD 0.19', T(6).dNPV_MUSD};
c(end+1,:) = {'because the desalination cost of USD 1.83', T(6).premium_MUSD};
c(end+1,:) = {'where injected water is more than 90', 100 * S.fracInjected_at_cTh};
c(end+1,:) = {'the increment falls from 3.50 to 2.74', T(7).dRF_pct};
c(end+1,:) = {'When low-salinity injection starts at day 1,500, after 1.0', S.late.pvBefore};
c(end+1,:) = {'and at a field water cut of 0.91', S.late.wctRef};
c(end+1,:) = {'the increment at the end of the horizon is 1.70', T(8).dRF_pct};
c(end+1,:) = {'is 1.70% OOIP and USD 2.43', T(8).dNPV_MUSD};
c(end+1,:) = {'Over the eight cases the increment ranges from 0.56', min([T.dRF_pct])};
c(end+1,:) = {'the increment ranges from 0.56 to 4.98', max([T.dRF_pct])};
c(end+1,:) = {'and from USD 0.19', min([T.dNPV_MUSD])};
c(end+1,:) = {'and from USD 0.19 to 12.72', max([T.dNPV_MUSD])};
% ---- Section 5.5 and Table 7 ---------------------------------------------
c(end+1,:) = {'The 30 simulations took 27.4', E.walltime_total_h};
c(end+1,:) = {'| Low-salinity, incremental recovery, % OOIP | 3.498', 100 * min(E.dRF_LS)};
c(end+1,:) = {'| 3.498 | 3.632', 100 * median(E.dRF_LS)};
c(end+1,:) = {'| 3.632 | 3.718', 100 * max(E.dRF_LS)};
c(end+1,:) = {'| 3.718 | 3.500', E.base(1)};
c(end+1,:) = {'| Low-salinity, incremental NPV, USD million | 8.525', min(E.dNPV_LS) / 1e6};
c(end+1,:) = {'| 8.525 | 8.918', median(E.dNPV_LS) / 1e6};
c(end+1,:) = {'| 8.918 | 9.173', max(E.dNPV_LS) / 1e6};
c(end+1,:) = {'| 9.173 | 8.551', E.base(2)};
c(end+1,:) = {'| Combination, incremental recovery, % OOIP | 10.749', 100 * min(E.dRF_combo)};
c(end+1,:) = {'| 10.749 | 12.363', 100 * median(E.dRF_combo)};
c(end+1,:) = {'| 12.363 | 13.646', 100 * max(E.dRF_combo)};
c(end+1,:) = {'| 13.646 | 12.898', E.base(3)};
c(end+1,:) = {'| Combination, incremental NPV, USD million | 29.322', min(E.dNPV_combo) / 1e6};
c(end+1,:) = {'| 29.322 | 32.900', median(E.dNPV_combo) / 1e6};
c(end+1,:) = {'| 32.900 | 37.422', max(E.dNPV_combo) / 1e6};
c(end+1,:) = {'| 37.422 | 36.656', E.base(4)};
c(end+1,:) = {'alone in all 10', E.nComboBeatsLS};
c(end+1,:) = {'the combination injected 37', min(lessInj)};
c(end+1,:) = {'the combination injected 37 to 53', max(lessInj)};
c(end+1,:) = {'less water and produced 54', min(lessProd)};
c(end+1,:) = {'less water and produced 54 to 73', max(lessProd)};
c(end+1,:) = {'the range over the realizations (3.50', 100 * min(E.dRF_LS)};
c(end+1,:) = {'the range over the realizations (3.50 to 3.72', 100 * max(E.dRF_LS)};
% ---- Sections 4.1, 4.2, 5.6 and Table 8 ----------------------------------
c(end+1,:) = {'the NPV was USD 193.29', Bd.Jproxy(1) / 1e6};
c(end+1,:) = {'and USD 197.25', VD(2).npv / 1e6};
c(end+1,:) = {'on the full schedule, a difference of 2.0', 100 * (VD(2).npv - Bd.Jproxy(1)) / VD(2).npv};
c(end+1,:) = {'gave values with a relative difference of 4.5x10^-11^', DET.rel_serial};
c(end+1,:) = {'differed from the original values by a median of 0.146', 100 * median(ALB.relDiff)};
c(end+1,:) = {'and at most 0.958', 100 * max(ALB.relDiff)};
c(end+1,:) = {'| 6 | 186.97', V.egg.searchBest(1) / 1e6};
c(end+1,:) = {'| 6 | 186.97 | 193.29', Bd.Jproxy(1) / 1e6};
c(end+1,:) = {'| 7 | 189.15', V.egg.searchBest(2) / 1e6};
c(end+1,:) = {'| 9 | 190.18', V.egg.searchBest(3) / 1e6};
c(end+1,:) = {'| 9 | 190.18 | 193.29 (3 calls) | 190.16', Bd.Jsurr(2) / 1e6};
c(end+1,:) = {'| 12 | 190.44', V.egg.searchBest(4) / 1e6};
c(end+1,:) = {'| 12 | 190.44 | 193.29 (3 calls) | 193.59', Bd.Jsurr(3) / 1e6};
c(end+1,:) = {'| 13 | 191.61', V.egg.searchBest(5) / 1e6};
c(end+1,:) = {'The best of the 10 randomly sampled designs is USD 191.73', V.egg.sampleBest / 1e6};
c(end+1,:) = {'the NPV increased from USD 182.55', V.egg.centralJ(1) / 1e6};
c(end+1,:) = {'million to USD 191.61', V.egg.centralJ(5) / 1e6};
c(end+1,:) = {'so the search evaluated 12', V.egg.nDistinct};
c(end+1,:) = {'had NPVs from USD 176.48', V.egg.sampleMin / 1e6};
c(end+1,:) = {'to USD 191.73 million, a spread of 8.4', V.egg.sampleSpread_pct};
c(end+1,:) = {'The best sampled design (2.04', V.egg.sampleBestDesign(1)};
c(end+1,:) = {'(2.04 PV, 1.64', V.egg.sampleBestDesign(2) * P.P.c_inj};
c(end+1,:) = {'start at 0.19', V.egg.sampleBestDesign(3)};
c(end+1,:) = {'after 13 calls by 0.06', V.egg.sample_vs_search13_pct};
c(end+1,:) = {'to its execution (0.146', 100 * median(ALB.relDiff)};
c(end+1,:) = {'its value (USD 191.53', ALB.J(6) / 1e6};
c(end+1,:) = {'a nominal slug of 2.4, 2.05', Bd.U(2,1)};
c(end+1,:) = {'a nominal slug of 2.4, 2.05, and 1.70', Bd.U(3,1)};
c(end+1,:) = {'their simulated NPVs are USD 193.29', Bd.Jver(1) / 1e6};
c(end+1,:) = {'their simulated NPVs are USD 193.29, 193.18', Bd.Jver(2) / 1e6};
c(end+1,:) = {'193.18, and 192.40', Bd.Jver(3) / 1e6};
c(end+1,:) = {'The first exceeds the pattern search by 3.38', V.egg.proxyLead_pct(1)};
c(end+1,:) = {'at 6 calls, 2.18', V.egg.proxyLead_pct(2)};
c(end+1,:) = {'at 7, 1.63', V.egg.proxyLead_pct(3)};
c(end+1,:) = {'at 9, 1.49', V.egg.proxyLead_pct(4)};
c(end+1,:) = {'at 12, and 0.87', V.egg.proxyLead_pct(5)};
c(end+1,:) = {'Its second nominee gave USD 190.16', Bd.Jver(5) / 1e6};
c(end+1,:) = {'it nominated a design (2.4 PV, 1.76', Bd.U(6,2) * P.P.c_inj};
c(end+1,:) = {'with an NPV of USD 193.59', Bd.Jver(6) / 1e6};
c(end+1,:) = {'which is 0.16', V.egg.surr_vs_proxy12_pct};
% ---- Section 5.7 and Table 9 ---------------------------------------------
c(end+1,:) = {'had an NPV of USD 3.3605', V.spe10.sampleBest / 1e6};
c(end+1,:) = {'the sample had a spread of 33.1', V.spe10.sampleSpread_pct};
c(end+1,:) = {'the search was 3.5', V.spe10.lead_pct(2)};
c(end+1,:) = {'at 13 calls, 6.3', V.spe10.lead_pct(3)};
c(end+1,:) = {'and at 20 calls, 12.5', V.spe10.lead_pct(4)};
c(end+1,:) = {'The difference at 6 calls (1.0', V.spe10.lead_pct(1)};
c(end+1,:) = {'| 6 | Not applicable | 3.3947', V.spe10.searchBest(1) / 1e6};
c(end+1,:) = {'| 10 | 3.3605 | 3.4772', V.spe10.searchBest(2) / 1e6};
c(end+1,:) = {'| 13 | 3.3605 | 3.5736', V.spe10.searchBest(3) / 1e6};
c(end+1,:) = {'| 20 | 3.3605 | 3.7795', V.spe10.searchBest(4) / 1e6};
c(end+1,:) = {'Of the 20 calls, 12', V.spe10.nDistinctValues};
c(end+1,:) = {'The best design injects polymer at 2.34', V.spe10.bestDesign(2) * P.P.c_inj};
% ---- Summary, Section 6.1, Conclusions -----------------------------------
c(end+1,:) = {'gave incremental recoveries of 7.24', 100 * P.dRF};
c(end+1,:) = {'gave incremental recoveries of 7.24 to 9.31', 100 * VD(2).dNp / OOIP};
c(end+1,:) = {'the result ranged from 0.56', min([T.dRF_pct])};
c(end+1,:) = {'the result ranged from 0.56 to 4.98', max([T.dRF_pct])};
c(end+1,:) = {'against 3.50', 100 * min(E.dRF_LS)};
c(end+1,:) = {'against 3.50 to 3.72', 100 * max(E.dRF_LS)};
c(end+1,:) = {'Polymer in low-salinity water gave 12.90', 100 * C.dRF};
c(end+1,:) = {'an incremental net present value (NPV) of USD 36.66', C.dNPV / 1e6};
c(end+1,:) = {'the range was 10.75', 100 * min(E.dRF_combo)};
c(end+1,:) = {'the range was 10.75 to 13.65', 100 * max(E.dRF_combo)};
c(end+1,:) = {'the combination injected 43', V.combo.lessInj_pct};
c(end+1,:) = {'reduced water handling supplied USD 8.0', V.combo.injWater + V.combo.prodWater};
c(end+1,:) = {'a 13-call pattern search differed by 0.06', V.egg.sample_vs_search13_pct};
c(end+1,:) = {'exceeded the pattern search by 0.9', V.egg.proxyLead_pct(5)};
c(end+1,:) = {'exceeded the pattern search by 0.9 to 3.4', V.egg.proxyLead_pct(1)};
c(end+1,:) = {'the best of 10 sampled designs by 3.5', V.spe10.lead_pct(2)};
c(end+1,:) = {'changes the NPV by 0.146', 100 * median(ALB.relDiff)};
c(end+1,:) = {'(median) and up to 0.958', 100 * max(ALB.relDiff)};
c(end+1,:) = {'The coarse and full schedules differ by 2.0', 100 * (VD(2).npv - Bd.Jproxy(1)) / VD(2).npv};
c(end+1,:) = {'at 6 to 12 calls (1.5', V.egg.proxyLead_pct(4)};
c(end+1,:) = {'at 6 to 12 calls (1.5 to 3.4', V.egg.proxyLead_pct(1)};
c(end+1,:) = {'and the two model classes by 0.096', 100 * L.relNull};
c(end+1,:) = {'3.50% for low-salinity waterflooding, and 12.90', 100 * C.dRF};
c(end+1,:) = {'Over 10 realizations the combination gave 10.75 to 13.65', 100 * max(E.dRF_combo)};
c(end+1,:) = {'moved the increment between 0.56 and 4.98', max([T.dRF_pct])};
c(end+1,:) = {'after 1.0 PV of waterflooding gave 1.70', T(8).dRF_pct};
c(end+1,:) = {'the combination injected 43% less water than the waterflood, and reduced water handling supplied 22', V.combo.waterShare_pct};
c(end+1,:) = {'were 0.9 to 3.4', V.egg.proxyLead_pct(1)};
c(end+1,:) = {'a pattern search was 3.5', V.spe10.lead_pct(2)};
c(end+1,:) = {'only at 6 and 7 calls (3.4', V.egg.proxyLead_pct(1)};
c(end+1,:) = {'only at 6 and 7 calls (3.4 and 2.2', V.egg.proxyLead_pct(2)};
c(end+1,:) = {'the smallest is a change of 0.96', 100 * (LS{7}.Np / LS{1}.Np - 1)};

% ---- Supplementary Material: table rows ------------------------------------
% Each row is written as printed. Every number in it is compared, in order,
% with the stored value; NaN marks a number that is not checked (a label or
% a count of calls that the repricing did not need).
LH  = ld('res_lhs.mat');
DT  = ld('res_direct.mat');
AM  = ld('res_amortize.mat');     AM = AM.A;
AQ4 = ld('res_amortize_q4.mat');  AQ4 = AQ4.R;
ANM = ld('res_amortize_nom.mat'); ANM = ANM.R;
S10 = ld('res_spe10.mat');        S10 = S10.R;
cm = P.P.c_inj;                   % concentrations are stored as fractions of it
wk = [1 2 3 5 6 7];               % run w4 was stopped and wrote no ledger
Lw = struct('u', {}, 'J', {}, 'kg', {}, 'secs', {});
for i = 1:numel(wk)
    Li = ld(sprintf('ledger_w%d.mat', wk(i))); Li = Li.LED(1);
    Lw(i) = struct('u', Li.u, 'J', Li.J, 'kg', Li.poly_kg, 'secs', Li.secs);
end
% nominees repriced in the pool against the same designs run separately
relPP = [];
for i = 1:size(ANM.U, 1)
    k = find(arrayfun(@(w) norm(w.u - ANM.U(i,:)) < 1e-4, Lw), 1);
    if ~isempty(k), relPP(end+1) = abs(ANM.J(i) - Lw(k).J) / abs(Lw(k).J); end %#ok<AGROW>
end
lsRow = @(k) [LS{k+1}.Np, LS{k+1}.npv/1e6, LS{k+1}.premium_MUSD, LS{k+1}.walltime_min];

r = {};
% Table S-1
r(end+1,:) = {'| Active cells | 18,553 | 33,000', [B0.ncell CTX.nCells]};
r(end+1,:) = {'| Pore volume, m^3^ | 9.499x10^5^ | 5.291x10^4^ |', [B0.PV CTX.PV]};
r(end+1,:) = {'| Oil originally in place, m^3^ | 8.549x10^5^ | 4.233x10^4^ |', [OOIP CTX.OOIP]};
r(end+1,:) = {'| Wells | 8 injectors, 4 producers | 1 injector, 4 producers |', [numel(B.wRef_m3day) NaN CTX.nInj CTX.nProd]};
r(end+1,:) = {'| Injector control | 79.5', B.wRef_m3day(1)};
r(end+1,:) = {'| Horizon, days | 3,600 |', B0.days};
r(end+1,:) = {'| Volume injected over the horizon, PV | 2.41 at target rate | 1.32 |', [V.horizonPV CTX.injPV]};
% Table S-2
r(end+1,:) = {'| Maximum polymer concentration | 3.0', P.P.c_inj};
r(end+1,:) = {'| Viscosity multiplier at maximum concentration | 20', P.P.muMult};
r(end+1,:) = {'| Maximum adsorption | 50x10^-6^', P.P.adsMax};
r(end+1,:) = {'| Langmuir constant $b$ | 10', P.P.bLang};
r(end+1,:) = {'| Rock density | 2,650', P.P.rhoRock};
r(end+1,:) = {'| Inaccessible pore volume | 0.05 |', P.P.dps};
r(end+1,:) = {'| Residual resistance factor | 1.3', P.P.rrf};
r(end+1,:) = {'| Mixing parameter | 1.0 |', P.P.mixPar};
r(end+1,:) = {'| Salinity of formation water and upper limit of interpolation | 35', L.P.cHS};
r(end+1,:) = {'| Salinity of injected water and lower limit of interpolation | 1.75', L.P.cLS};
r(end+1,:) = {'| Residual oil saturation, high and low salinity | 0.15 and 0.10 |', [L.P.sorHS L.P.sorLS]};
r(end+1,:) = {'| Factor on the low-salinity water relative permeability | 0.9 |', L.P.fwEnd};
r(end+1,:) = {'| Polymer concentration in the combination | 1.875', C.P.cinj_poly};
% Table S-5: design, slug, concentration, start, NPV
s5 = {'| 1 | 1.6041 | 2.897 | 0.2970 | 188.587 |'
      '| 2 | 1.5940 | 0.682 | 0.0775 | 186.891 |'
      '| 3 | 1.3665 | 1.967 | 0.9939 | 178.660 |'
      '| 4 | 0.4425 | 1.149 | 0.4895 | 176.477 |'
      '| 5 | 1.0364 | 1.416 | 0.6598 | 182.206 |'
      '| 6 | 2.0367 | 1.637 | 0.1922 | 191.725 |'
      '| 7 | 2.2608 | 2.292 | 0.7088 | 182.321 |'
      '| 8 | 0.9050 | 2.501 | 0.8196 | 180.025 |'
      '| 9 | 1.8864 | 0.555 | 0.5045 | 180.263 |'
      '| 10 | 0.6582 | 1.803 | 0.3325 | 183.477 |'};
for k = 1:10
    r(end+1,:) = {s5{k}, [k, LH.X(k,1), cm*LH.X(k,2), LH.X(k,3), LH.Y(k)/1e6]}; %#ok<AGROW>
end
% Table S-6: call, slug, concentration, start, NPV, best so far
s6 = {'| 1 | 1.4 | 1.688 | 0.50 | 186.591 | 186.591 |'
      '| 2 | 1.9 | 1.688 | 0.50 | 186.861 | 186.861 |'
      '| 3 | 0.9 | 1.688 | 0.50 | 184.131 | 186.861 |'
      '| 4 | 1.4 | 2.344 | 0.50 | 186.974 | 186.974 |'
      '| 5 | 1.4 | 1.031 | 0.50 | 184.292 | 186.974 |'
      '| 6 | 1.4 | 1.688 | 0.75 | 182.551 | 186.974 |'
      '| 7 | 1.4 | 1.688 | 0.25 | 189.153 | 189.153 |'
      '| 8 | 1.9 | 1.688 | 0.25 | 190.183 | 190.183 |'
      '| 9 | 0.9 | 1.688 | 0.25 | 186.029 | 190.183 |'
      '| 10 | 1.4 | 2.344 | 0.25 | 190.442 | 190.442 |'
      '| 11 | 1.4 | 1.031 | 0.25 | 188.669 | 190.442 |'
      '| 12 | 1.4 | 1.688 | 0.50 | 186.591 | 190.442 |'
      '| 13 | 1.4 | 1.688 | 0.00 | 191.614 | 191.614 |'};
for k = 1:13
    t = DT.trace(k);
    r(end+1,:) = {s6{k}, [k, t.u(1), cm*t.u(2), t.u(3), t.J/1e6, t.best/1e6]}; %#ok<AGROW>
end
% Table S-7: slug, concentration, NPV, polymer mass in t, run time in s
lw = @(i) [Lw(i).u(1), cm*Lw(i).u(2), Lw(i).J/1e6, Lw(i).kg/1e3, Lw(i).secs];
r(end+1,:) = {'| Proxy | 2.4 | 1.875 | 193.285 | 2,096 | 1,720 |', lw(1)};
r(end+1,:) = {'| Proxy | 2.0522 | 1.875 | 193.184 | 1,911 | 1,816 |', lw(2)};
r(end+1,:) = {'| Proxy | 1.7043 | 1.875 | 192.401 | 1,624 | 1,890 |', lw(3)};
r(end+1,:) = {'| Surrogate, 5 designs | 2.4 | 3.0 | Run stopped |', [Bd.nTrList(1), Bd.U(4,1), cm*Bd.U(4,2)]};
r(end+1,:) = {'| Surrogate, 5 designs | 2.4 | 2.586 | 190.163 | 2,434 | 1,674 |', [Bd.nTrList(1) lw(4)]};
r(end+1,:) = {'| Surrogate, 8 designs | 2.4 | 1.757 | 193.592 | 2,035 | 1,821 |', [Bd.nTrList(2) lw(5)]};
r(end+1,:) = {'| Surrogate, 8 designs | 2.4 | 1.342 | 192.417 | 1,799 | 2,077 |', [Bd.nTrList(2) lw(6)]};
% Table S-8
r(end+1,:) = {'| Separate process, repeated | 1 | Not applicable | 4.5x10^-11^ (relative) |', [size(DET.u,1), DET.rel_serial]};
r(end+1,:) = {'| Separate processes vs. parallel pool of four | 10 | 0.146% | 0.958% |', ...
              [numel(ALB.relDiff), 100*median(ALB.relDiff), 100*max(ALB.relDiff)]};
r(end+1,:) = {'| Seven separate processes vs. parallel pool of four | 3 | 0.090% | 0.117% |', ...
              [numel(relPP), 100*median(relPP), 100*max(relPP)]};
% Table S-9
r(end+1,:) = {'| Rate histories stored (one time) | 4 | 10 |', [size(ANM.U,1), size(ALB.X,1)]};
r(end+1,:) = {'| Oil price USD 50/bbl | 0 | 0 | 135.07 | 133.73 |', ...
              [AM(2).oil_usd_bbl, NaN, NaN, AM(2).proxyBest/1e6, AM(2).libBest/1e6]};
r(end+1,:) = {'| Water handling USD 3.00/bbl | 0 | 0 | 189.92 | 187.22 |', ...
              [AM(3).wprod_usd_bbl, NaN, NaN, AM(3).proxyBest/1e6, AM(3).libBest/1e6]};
r(end+1,:) = {'| Largest slug 1.2 PV | 3 | 0 | 189.71 | 183.48 |', ...
              [AM(4).ubSlug, size(AQ4.U,1), NaN, max(AQ4.J)/1e6, ...
               max(ALB.J_original(ALB.X(:,1) <= AM(4).ubSlug))/1e6]};
% Table S-10: call, slug, concentration, start, NPV
s10 = {'| 1 | 1.4 | 1.688 | 0.50 | 2.9653 |'
       '| 2 | 1.9 | 1.688 | 0.50 | 2.9653 |'
       '| 3 | 0.9 | 1.688 | 0.50 | 2.9653 |'
       '| 4 | 1.4 | 2.344 | 0.50 | 3.0771 |'
       '| 5 | 1.4 | 2.344 | 0.75 | 2.7227 |'
       '| 6 | 1.4 | 2.344 | 0.25 | 3.3947 |'
       '| 7 | 1.9 | 2.344 | 0.25 | 3.3947 |'
       '| 8 | 0.9 | 2.344 | 0.25 | 3.3618 |'
       '| 9 | 1.4 | 3.0 | 0.25 | 3.4772 |'
       '| 10 | 1.4 | 3.0 | 0.50 | 3.1463 |'
       '| 11 | 1.4 | 3.0 | 0.00 | 3.5736 |'
       '| 12 | 1.9 | 3.0 | 0.00 | 3.5736 |'
       '| 13 | 0.9 | 3.0 | 0.00 | 3.4708 |'
       '| 14 | 1.4 | 2.344 | 0.00 | 3.7795 |'
       '| 15 | 1.4 | 2.344 | 0.25 | 3.3947 |'
       '| 16 | 1.9 | 2.344 | 0.00 | 3.7795 |'
       '| 17 | 0.9 | 2.344 | 0.00 | 3.6732 |'
       '| 18 | 1.4 | 3.0 | 0.00 | 3.5736 |'
       '| 19 | 1.4 | 1.688 | 0.00 | 3.6188 |'
       '| 20 | 1.4 | 2.344 | 0.25 | 3.3947 |'};
for k = 1:20
    t = S10.trace(k);
    r(end+1,:) = {s10{k}, [k, t.u(1), cm*t.u(2), t.u(3), t.J/1e6]}; %#ok<AGROW>
end
% Table S-14, weights in the caption
r(end+1,:) = {'The resulting weights are 0.338, 0.222, 0.152, 0.112, 0.079, 0.057, and 0.040.', O.weights(:)'};
% Table S-16: cumulative oil, NPV, desalination cost, run time; cases in
% the order of the table
r(end+1,:) = {'| 495,955 | 169.861 | 0.000 | 51 |', lsRow(0)};
r(end+1,:) = {'| 525,878 | 178.413 | 1.832 | 50 |', lsRow(1)};
r(end+1,:) = {'| 513,014 | 174.149 | 1.832 | 50 |', lsRow(2)};
r(end+1,:) = {'| 538,491 | 182.580 | 1.832 | 49 |', lsRow(3)};
r(end+1,:) = {'| 500,703 | 170.056 | 1.832 | 50 |', lsRow(6)};
r(end+1,:) = {'| 531,122 | 180.620 | 1.832 | 47 |', lsRow(4)};
r(end+1,:) = {'| 520,679 | 176.258 | 1.832 | 47 |', lsRow(5)};
r(end+1,:) = {'| 519,384 | 175.755 | 1.832 | 48 |', lsRow(7)};
r(end+1,:) = {'| 510,525 | 172.288 | 0.847 | 29 |', lsRow(8)};

% ---- statements that are true or false -----------------------------------
mv = V.spe10.moves;
q = {};
q(end+1,:) = {'repeat of the reference reproduces the stored cumulative oil exactly', S.relRef_vs_stored == 0};
q(end+1,:) = {'repeat of the base case reproduces the stored cumulative oil exactly', S.relBase_vs_stored == 0};
q(end+1,:) = {'same design as a separate process agrees to 1e-10', DET.rel_serial < 1e-10};
q(end+1,:) = {'S1 shortlist unchanged in all combinations', O.sens(1).nBaseShortlist == O.sens(1).nCorners};
q(end+1,:) = {'S3 unchanged in all combinations', O.sens(3).nBaseGateSet == O.sens(3).nCorners};
q(end+1,:) = {'five methods pass for S1, three for S2, one for S3', ...
              sum(O.cases(1).gate) == 5 && sum(O.cases(2).gate) == 3 && sum(O.cases(3).gate) == 1};
q(end+1,:) = {'rank correlation of unity for S1 and S2', O.cases(1).rho == 1 && O.cases(2).rho == 1};
q(end+1,:) = {'six realizations have stored volumes', sum(ok6) == 6};
q(end+1,:) = {'SPE10 search improves by concentration at calls 4, 9, 14 and by start at 6, 11', ...
              isequal([mv.call], [4 6 9 11 14]) && ...
              isequal({mv.variable}, {'concentration', 'start', 'concentration', 'start', 'concentration'})};
q(end+1,:) = {'pattern search center start volume 0.5, 0.25, 0', isequal(V.egg.centralStart(3:5), [0.5 0.25 0])};
q(end+1,:) = {'pool value of the best sampled design is below the pattern search', ALB.J(6) < Bd.Jdirect_best};
q(end+1,:) = {'combination NPV components sum to the increment', abs(V.combo.total - V.combo.dNPV) < 1e-6};
q(end+1,:) = {'late start gives about half of the base increment', abs(S.late.ratio_to_base - 0.5) < 0.05};
q(end+1,:) = {'proxy lead exceeds the coarse-to-full difference at 6 and 7 calls only', ...
              all(V.egg.proxyLead_pct(1:2) > 100 * (VD(2).npv - Bd.Jproxy(1)) / VD(2).npv) && all(V.egg.proxyLead_pct(3:5) < 100 * (VD(2).npv - Bd.Jproxy(1)) / VD(2).npv)};
q(end+1,:) = {'Table S-7 rows: three proxy, two five-design and two eight-design surrogate nominees', ...
              isequal(cellstr(Bd.owner(:))', {'proxy', 'proxy', 'proxy', 'surr5', 'surr5', 'surr8', 'surr8'}) && ...
              all(arrayfun(@(i) norm(Lw(i).u - Bd.U(wk(i),:)) < 1e-4, 1:numel(wk)))};
q(end+1,:) = {'Table S-16 inputs of cases 1 to 8', ...
              isequal(round([T.dSor], 4), [0.05 0.025 0.075 0.05 0.05 0 0.05 0.05]) && ...
              isequal(round([T.fwEnd], 2), [0.9 0.9 0.9 0.8 1.0 0.9 0.9 0.9]) && ...
              isequal([T.cTh], [35 35 35 35 35 35 5 35]) && isequal([T.tStart_day], [0 0 0 0 0 0 0 1500])};

negValue = {'a recovery factor of 0.5807', 0.9999};
negText  = {'this phrase is not in the manuscript 1.23', 1.23};
negRow   = {'| 1 | 1.6041 | 2.897 | 0.2970 | 188.587 |', [1, LH.X(1,1), cm*LH.X(1,2), LH.X(1,3), 188.5]};

sm = getenv('R1_SUPP');
if isempty(sm)
    sm = fullfile(fileparts(here), 'REVISION_R1', 'build', 'supplement_R1.md');
end
haveSupp = exist(sm, 'file') == 2;
stxt = '';
if haveSupp
    fid = fopen(sm, 'r', 'n', 'UTF-8');
    stxt = fread(fid, '*char')';
    fclose(fid);
    stxt = strrep(stxt, char(215), 'x');
end

nAgree = 0; nAbsent = 0; nBad = 0;
for i = 1:size(c, 1)
    why = checkClaim(txt, c{i,1}, c{i,2}, haveText);
    switch why
        case 'agree',  nAgree = nAgree + 1;
        case 'absent', nAbsent = nAbsent + 1;
            fprintf('ABSENT   %s\n', c{i,1});
        otherwise,     nBad = nBad + 1;
            fprintf('MISMATCH %s  (stored %.8g)\n', c{i,1}, c{i,2});
    end
end
nTrue = 0;
for i = 1:size(q, 1)
    if q{i,2}, nTrue = nTrue + 1; else, fprintf('FALSE    %s\n', q{i,1}); end
end
nRow = 0; nCell = 0;
for i = 1:size(r, 1)
    [why, n] = checkRow(stxt, r{i,1}, r{i,2}, haveSupp);
    nCell = nCell + n;
    if strcmp(why, 'agree'), nRow = nRow + 1;
    else, fprintf('%-8s %s\n', upper(why), r{i,1}); end
end
ctrlValue = strcmp(checkClaim(txt, negValue{1}, negValue{2}, haveText), 'mismatch');
ctrlRow = strcmp(checkRow(stxt, negRow{1}, negRow{2}, haveSupp), 'mismatch');
ctrlText = true;
if haveText
    ctrlText = strcmp(checkClaim(txt, negText{1}, negText{2}, haveText), 'absent');
end

fprintf('\n%d numerical claims: %d agree, %d not found in the text, %d disagree\n', ...
        size(c,1), nAgree, nAbsent, nBad);
fprintf('%d statements: %d true\n', size(q,1), nTrue);
fprintf('%d table rows of the Supplementary Material: %d agree (%d numbers compared)\n', ...
        size(r,1), nRow, nCell);
fprintf('controls: wrong value rejected %d, wrong row rejected %d, absent phrase detected %d\n', ...
        ctrlValue, ctrlRow, ctrlText);
if ~haveText, fprintf('the manuscript text was not available; values only\n'); end
if ~haveSupp, fprintf('the supplement text was not available; values only\n'); end
if nAgree == size(c,1) && nTrue == size(q,1) && nRow == size(r,1) && ctrlValue && ctrlRow && ctrlText
    fprintf('ALL CHECKS PASSED\n');
else
    fprintf('CHECKS FAILED\n');
end
end

% ==========================================================================
function [why, n] = checkRow(txt, lit, vals, haveText)
% every number of the row against vals, in order
n = 0;
if haveText && ~contains(txt, lit)
    why = 'absent';
    return
end
u = regexprep(lit, '(?<=\d),(?=\d{3})', '');
tk = regexp(u, '\d+\.?\d*x10\^-?\d+\^|\^[^\^]*\^|\d+\.?\d*', 'match');
tk = tk(~startsWith(tk, '^'));          % superscripts of units
if numel(tk) ~= numel(vals)
    why = 'count';
    return
end
why = 'agree';
for j = 1:numel(tk)
    if isnan(vals(j)), continue; end
    n = n + 1;
    e = regexp(tk{j}, '^(\d+\.?\d*)x10\^(-?\d+)\^$', 'tokens', 'once');
    if isempty(e)
        printed = str2double(tk{j});
        lastPlace = 10^(-numDecimals(tk{j}));
    else
        printed = str2double(e{1}) * 10^str2double(e{2});
        lastPlace = 10^(str2double(e{2}) - numDecimals(e{1}));
    end
    if abs(vals(j) - printed) > 0.5 * lastPlace * (1 + 1e-9) + 1e-12
        why = 'mismatch';
    end
end
end

function why = checkClaim(txt, lit, val, haveText)
if haveText && ~contains(txt, lit)
    why = 'absent';
    return
end
u = regexprep(lit, '(?<=\d),(?=\d{3})', '');
tk = regexp(u, '(\d+\.?\d*)x10\^(-?\d+)\^$', 'tokens', 'once');
if ~isempty(tk)
    printed = str2double(tk{1}) * 10^str2double(tk{2});
    lastPlace = 10^(str2double(tk{2}) - numDecimals(tk{1}));
else
    u = regexprep(u, '\^[^\^]*\^', ' ');
    m = regexp(u, '\d+\.?\d*', 'match');
    assert(~isempty(m), 'claim carries no number: %s', lit);
    m = m{end};
    printed = str2double(m);
    lastPlace = 10^(-numDecimals(m));
end
if abs(val - printed) <= 0.5 * lastPlace * (1 + 1e-9) + 1e-12
    why = 'agree';
else
    why = 'mismatch';
end
end

function n = numDecimals(s)
d = regexp(s, '\.(\d+)', 'tokens', 'once');
if isempty(d), n = 0; else, n = numel(d{1}); end
end
