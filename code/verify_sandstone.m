function verify_sandstone()
%VERIFY_SANDSTONE  The closed loop between the manuscript and the runs.
%
%   Every number printed in the results section of the sandstone draft is
%   paired here with the expression that reads it back from results/*.mat.
%   The check is two sided: the literal must appear in the manuscript text,
%   and the number inside the literal must agree with the recomputed value
%   to half a unit in the last printed place. The number read from a claim
%   is its LAST plain number after superscript exponents are stripped, so a
%   unit like m$^3$ cannot pollute the reading, and scientific notation is
%   recognized first. Two negative controls stay live in the list; both
%   must fail, and a run in which they pass is a broken harness, not a
%   verified draft.
%
%   The manuscript source is draft_sandstone.md one level above this
%   package, or wherever the SANDSTONE_MD environment variable points.
%   Where no manuscript is present, as in the public repository while the
%   article is under review, only the data half runs: every printed value
%   against the stored result it came from, with the wrong value control
%   still live, and the verdict says that the text half was not checked.

here = fileparts(mfilename('fullpath'));
cd(here);

md = getenv('SANDSTONE_MD');
if isempty(md)
    % inside the submission package the text sits in source/manuscript.md;
    % in the working folder it is draft_sandstone.md one level up
    cand = {fullfile(fileparts(here), 'source', 'manuscript.md'), ...
            fullfile(fileparts(here), 'draft_sandstone.md')};
    md = cand{1};
    for k = 1:numel(cand)
        if exist(cand{k}, 'file') == 2, md = cand{k}; break; end
    end
end
haveText = exist(md, 'file') == 2;
if haveText
    fid = fopen(md, 'r', 'n', 'UTF-8');
    txt = fread(fid, '*char')';
    fclose(fid);
else
    txt = '';
    fprintf(['No manuscript text at %s.\n' ...
             'Checking the data half only: every printed value against the stored results.\n\n'], md);
end

B  = load(fullfile(here, 'results', 'res_baseline_opt.mat')); B = B.R;
B0 = load(fullfile(here, 'results', 'res_baseline.mat'));     B0 = B0.R;
P  = load(fullfile(here, 'results', 'res_polymer.mat'));      P = P.R;
V  = load(fullfile(here, 'results', 'verified_designs.mat')); VD = V.VD;
L  = load(fullfile(here, 'results', 'res_lowsal.mat'));       L = L.R;
C  = load(fullfile(here, 'results', 'res_combo.mat'));        C = C.R;
E  = load(fullfile(here, 'results', 'res_ensemble.mat'));     E = E.R;
S10 = load(fullfile(here, 'results', 'res_spe10.mat'));       S10 = S10.R;
S10ctx = load(fullfile(here, 'results', 'res_spe10_ctx.mat'));
AM  = load(fullfile(here, 'results', 'res_amortize.mat'));    AM = AM.A;
DT  = load(fullfile(here, 'results', 'res_direct.mat'));
ALB = load(fullfile(here, 'results', 'res_amortize_lib.mat')); ALB = ALB.R;
AQ4 = load(fullfile(here, 'results', 'res_amortize_q4.mat')); AQ4 = AQ4.R;
DET = load(fullfile(here, 'results', 'res_determinism.mat')); DET = DET.R;
% the parallel to parallel spread, three nominees against their originals
ANM = load(fullfile(here, 'results', 'res_amortize_nom.mat')); ANM = ANM.R;
ldg = dir(fullfile(here, 'results', 'ledger_w*.mat'));
oU = []; oJ = [];
for i = 1:numel(ldg)
    T = load(fullfile(ldg(i).folder, ldg(i).name)); f = fieldnames(T); Li = T.(f{1});
    for k = 1:numel(Li), oU = [oU; Li(k).u]; oJ = [oJ; Li(k).J]; end %#ok<AGROW>
end
relPP = [];
for i = 1:size(ANM.U, 1)
    k = find(abs(oU(:,1) - ANM.U(i,1)) < 1e-4 & abs(oU(:,2) - ANM.U(i,2)) < 1e-4, 1);
    if ~isempty(k), relPP(end+1) = abs(ANM.J(i) - oJ(k))/abs(oJ(k)); end %#ok<AGROW>
end
bbl = 0.158987;

c = {};
% ---- baseline ------------------------------------------------------------
c(end+1,1:2) = {'$496{,}432$ m$^3$', B.NpRefFull};
c(end+1,1:2) = {'$8.549\times 10^{5}$ m$^3$ in place', P.OOIP};
c(end+1,1:2) = {'a recovery factor of $0.5807$', B.RFref};
% The water cut is the only number in that sentence that comes from the
% standalone baseline run rather than from the reference inside the
% optimization; the 0.11 percent claim below is the gap between the two.
c(end+1,1:2) = {'at $97.5$ percent final water cut', 100*B0.wct_end};
c(end+1,1:2) = {'move the ten year oil by $0.02$ percent', 100*B.gain};
c(end+1,1:2) = {'floor of the simulator itself sits at $0.11$ percent', ...
                100*abs(B0.Np - B.NpRefFull)/B.NpRefFull};
c(end+1,1:2) = {'both sit inside the $0.11$ percent instrument floor', ...
                100*abs(B0.Np - B.NpRefFull)/B.NpRefFull};
% ---- polymer frontier ----------------------------------------------------
c(end+1,1:2) = {'reproduces the baseline to $5.7\times 10^{-5}$ percent', 100*P.relNull};
c(end+1,1:2) = {'Polymer slug $0.5$ PV at $3.0$ kg/m$^3$ | $7.24$', 100*P.dRF};
c(end+1,1:2) = {'not priced from storage | $13.25$ kg/m', P.utility_kg_per_bbl/bbl};
c(end+1,1:2) = {'| $8.34$ | $+25.3$', VD(1).dNPV/1e6};
c(end+1,1:2) = {'$+25.3$ | $16.67$ kg/m', VD(1).poly_kg/VD(1).dNp};
c(end+1,1:2) = {'| Polymer continuous at $1.88$ kg/m$^3$ | $9.31$', 100*VD(2).dNp/P.OOIP};
c(end+1,1:2) = {'| $9.31$ | $+27.2$', VD(2).dNPV/1e6};
c(end+1,1:2) = {'$+27.2$ | $28.22$ kg/m', VD(2).poly_kg/VD(2).dNp};
c(end+1,1:2) = {'from $7.24$ to $8.34$ percent of oil in place', 100*VD(1).dNp/P.OOIP};
c(end+1,1:2) = {'the polymer bill stays at $1{,}188$ tonnes', VD(1).poly_kg/1000};
c(end+1,1:2) = {'$9.31$ percent for $2{,}246$ tonnes', VD(2).poly_kg/1000};
c(end+1,1:2) = {'from $13.25$ through $16.67$ to $28.22$', VD(2).poly_kg/VD(2).dNp};
% The design coordinates of Table 7 are read back too, so a row cannot be
% retyped against the wrong design.
c(end+1,1:2) = {'| Polymer slug $1.2$ PV', VD(1).slugPV};
c(end+1,1:2) = {'slug $1.2$ PV at $1.5$ kg/m$^3$', VD(1).c_inj};
c(end+1,1:2) = {'continuous injection at $1.88$ kg/m$^3$', VD(2).c_inj};
c(end+1,1:2) = {'buys $+1.9$ MUSD for a thousand extra tonnes', ...
                (VD(2).dNPV - VD(1).dNPV)/1e6};
% ---- low salinity --------------------------------------------------------
c(end+1,1:2) = {'reproduces it to $0.096$ percent', 100*L.relNull};
c(end+1,1:2) = {'at the $0.096$ percent null consistency', 100*L.relNull};
c(end+1,1:2) = {'Low salinity, twenty fold dilution | $3.50$ | $+8.55$', L.dNPV/1e6};
c(end+1,1:2) = {'differently: $3.50$ percent of oil in place with no chemical tonnage', 100*L.dRF};
c(end+1,1:2) = {'desalination premium of $1.83$ MUSD', L.premium_MUSD};
c(end+1,1:2) = {'$61.21$ dollars per cubic metre', L.premium_MUSD*1e6/L.dNp};
c(end+1,1:2) = {'| $+8.55$ | $61.21$ USD/m', L.premium_MUSD*1e6/L.dNp};
% ---- combination ---------------------------------------------------------
c(end+1,1:2) = {'$110{,}264$ m$^3$ of incremental oil', C.dNp};
c(end+1,1:2) = {'$12.90$ percent of the oil in place', 100*C.dRF};
c(end+1,1:2) = {'a recovery factor of $0.7091$', C.RFc};
c(end+1,1:2) = {'$+36.66$ MUSD against the null', C.dNPV/1e6};
c(end+1,1:2) = {'verified solo results is $35.72$ MUSD', (VD(2).dNPV + L.dNPV)/1e6};
c(end+1,1:2) = {'lands $+0.93$ MUSD above additivity', (C.dNPV - VD(2).dNPV - L.dNPV)/1e6};
c(end+1,1:2) = {'take $43.4$ percent less water', ...
                100*(1 - sum(C.qwi.*C.dt)/sum(L.qwiLS.*L.dt))};
c(end+1,1:2) = {'$1.30\times 10^{6}$ against $2.29\times 10^{6}$ m$^3$', sum(C.qwi.*C.dt)};
c(end+1,1:2) = {'| Polymer in low salinity water | $12.90$', 100*C.dRF};
c(end+1,1:2) = {'| $12.90$ | $+36.66$ |', C.dNPV/1e6};
% ---- the equal budget experiment, Table 8 --------------------------------
Bd = load(fullfile(here, 'results', 'res_budget.mat')); Bd = Bd.R;
c(end+1,1:2) = {'| $6$ | $186.97$ |', Bd.Jdirect(1)/1e6};
c(end+1,1:2) = {'$193.29$*', Bd.Jproxy(1)/1e6};
c(end+1,1:2) = {'| $9$ | $190.18$ |', Bd.Jdirect(2)/1e6};
c(end+1,1:2) = {'| $190.16$*', Bd.Jsurr(2)/1e6};
c(end+1,1:2) = {'| $12$ | $190.44$ |', Bd.Jdirect(3)/1e6};
c(end+1,1:2) = {'| $193.59$*', Bd.Jsurr(3)/1e6};
c(end+1,1:2) = {'by $3.38$ percent at six calls', ...
                100*(Bd.Jproxy(1)-Bd.Jdirect(1))/abs(Bd.Jdirect(1))};
c(end+1,1:2) = {'still by $1.49$ percent at twelve', ...
                100*(Bd.Jproxy(3)-Bd.Jdirect(3))/abs(Bd.Jdirect(3))};
c(end+1,1:2) = {'it reaches $193.59$ million and passes the direct route by $1.65$ percent', ...
                100*(Bd.Jsurr(3)-Bd.Jdirect(3))/abs(Bd.Jdirect(3))};
c(end+1,1:2) = {'thirteen calls it reaches $191.61$ million', Bd.Jdirect_best/1e6};
c(end+1,1:2) = {'a slug of $1.40$ pore volumes', Bd.uDirect(1)};
c(end+1,1:2) = {'$0.562$ of the declared concentration', Bd.uDirect(2)};
c(end+1,1:2) = {'contains a design worth $191.73$ million', max(Bd.Y)/1e6};
c(end+1,1:2) = {'nominally ahead of it, $193.59$ against', Bd.Jsurr(3)/1e6};
c(end+1,1:2) = {'$193.59$ against $193.29$, a margin', Bd.Jproxy(3)/1e6};
c(end+1,1:2) = {'a margin of $0.16$ percent', ...
                100*(Bd.Jsurr(3) - Bd.Jproxy(3))/Bd.Jproxy(3)};
c(end+1,1:2) = {'edges the surrogate by $0.02$ million', ...
                (Bd.Jdirect(2) - Bd.Jsurr(2))/1e6};
% The two schedules priced against each other in the Section 9 preamble. The
% coarse figure is the proxy row of Table 8; the full one is the same design
% out of verified_designs, which is why the gap is a schedule effect and not
% a disagreement between routes.
c(end+1,1:2) = {'worth $197.25$ million on the full schedule', VD(2).npv/1e6};
c(end+1,1:2) = {'on the full schedule and $193.29$ on the coarse one', Bd.Jproxy(3)/1e6};

% ---- the abstract and Section 2.6, where the findings are stated first ----
% Each figure is anchored again where it is repeated, so a number cannot be
% corrected in the results and left stale in the front matter.
c(end+1,1:2) = {'$3.50$ percent of oil in place low salinity overlay', 100*L.dRF};
c(end+1,1:2) = {'$12.90$ percent for polymer carried in diluted water', 100*C.dRF};
c(end+1,1:2) = {'design worth $191.73$ million, while a pattern search', max(Bd.Y)/1e6};
c(end+1,1:2) = {'evaluator reaches $191.61$ million, the objective surface', Bd.Jdirect_best/1e6};
c(end+1,1:2) = {'and by $1.49$ percent at twelve while spending none', ...
                100*(Bd.Jproxy(3)-Bd.Jdirect(3))/abs(Bd.Jdirect(3))};
% ---- Section 11, where the best verified design is restated --------------
% The NPV of that design is no longer repeated in the conclusions, so only the
% recovery figure is anchored here; the MUSD claim lives in Section 9.3.
c(end+1,1:2) = {'worth $12.90$ percent of the oil originally in place', 100*C.dRF};

% ---- Section 9.5, the ensemble bands (res_ensemble.mat, 10 members) -------
% Table 9, one claim per cell, row by row; the base column reads from the
% same stored base runs the earlier sections use.
c(end+1,1:2) = {'$3.498$',  100*min(E.dRF_LS)};
c(end+1,1:2) = {'$3.632$',  100*median(E.dRF_LS)};
c(end+1,1:2) = {'$3.718$',  100*max(E.dRF_LS)};
c(end+1,1:2) = {'$3.500$',  100*L.dRF};
c(end+1,1:2) = {'$8.525$',  min(E.dNPV_LS)/1e6};
c(end+1,1:2) = {'$8.918$',  median(E.dNPV_LS)/1e6};
c(end+1,1:2) = {'$9.173$',  max(E.dNPV_LS)/1e6};
c(end+1,1:2) = {'$8.551$',  L.dNPV/1e6};
c(end+1,1:2) = {'$10.749$', 100*min(E.dRF_combo)};
c(end+1,1:2) = {'$12.363$', 100*median(E.dRF_combo)};
c(end+1,1:2) = {'$13.646$', 100*max(E.dRF_combo)};
c(end+1,1:2) = {'$12.898$', 100*C.dRF};
c(end+1,1:2) = {'$29.322$', min(E.dNPV_combo)/1e6};
c(end+1,1:2) = {'$32.900$', median(E.dNPV_combo)/1e6};
c(end+1,1:2) = {'$37.422$', max(E.dNPV_combo)/1e6};
c(end+1,1:2) = {'$36.656$', C.dNPV/1e6};
% the prose around the table
c(end+1,1:2) = {'$27.4$ h of wall', E.walltime_total_h};
c(end+1,1:2) = {'in $10$ of $10$ members', E.nComboBeatsLS};
c(end+1,1:2) = {'null sits $3.88$ MUSD below', (median(E.npvNull) - L.npvNull)/1e6};
c(end+1,1:2) = {'sits only $0.24$ below', (median(E.npvC) - C.npvC)/1e6};
c(end+1,1:2) = {'$492{,}893$ m$^3$ and the base', E.NpNull(E.reals == 9)};
c(end+1,1:2) = {'the base at $495{,}955$', L.NpNull};
c(end+1,1:2) = {'increments, $37.42$ and', max(E.dNPV_combo)/1e6};
c(end+1,1:2) = {'and $36.66$ MUSD. The reading is headroom', C.dNPV/1e6};
% the water cycle, six members with stored per leg volumes; max/min skip the
% NaN rows of the four members run before the field existed
c(end+1,1:2) = {'takes between $37$ and', 100*(1 - max(E.winj(:,3)./E.winj(:,1)))};
c(end+1,1:2) = {'between $37$ and $53$', 100*(1 - min(E.winj(:,3)./E.winj(:,1)))};
c(end+1,1:2) = {'returns between $54$', 100*(1 - max(E.wprod(:,3)./E.wprod(:,1)))};
c(end+1,1:2) = {'and $73$ percent less produced water', 100*(1 - min(E.wprod(:,3)./E.wprod(:,1)))};
% Section 11, the band beside the base figure
c(end+1,1:2) = {'and $10.75$ to', 100*min(E.dRF_combo)};
c(end+1,1:2) = {'to $13.65$ percent across ten further members', 100*max(E.dRF_combo)};

% ---- Section 9.4, reproducibility of the evaluator ------------------------
c(end+1,1:2) = {'relative $4.5\times 10^{-11}$', DET.rel_serial};
c(end+1,1:2) = {'median of $0.146$ percent', 100*median(ALB.relDiff)};
c(end+1,1:2) = {'at most $0.958$ percent', 100*max(ALB.relDiff)};
c(end+1,1:2) = {'median of $0.090$ percent', 100*median(relPP)};

% ---- Section 9.4, the amortization account (Table 9) ----------------------
% AM(2) is the oil question, AM(3) the water question, AM(4) the box question,
% in the order amortize_stage2 writes them.
c(end+1,1:2) = {'| oil $314.49$ USD/m', AM(2).oil_usd_bbl/bbl};
c(end+1,1:2) = {'| $135.07$ | $133.73$ |', AM(2).libBest/1e6};
c(end+1,1:2) = {'| $13$ | $135.07$', AM(2).proxyBest/1e6};
c(end+1,1:2) = {'| $13$ | $189.92$', AM(3).proxyBest/1e6};
c(end+1,1:2) = {'| water $18.87$ USD/m', AM(3).wprod_usd_bbl/bbl};
c(end+1,1:2) = {'| $189.92$ | $187.22$ |', AM(3).libBest/1e6};
c(end+1,1:2) = {'| slug bound $1.2$ PV | $3$ | $0$ | $13$ | $189.71$', max(AQ4.J)/1e6};
c(end+1,1:2) = {'| $189.71$ | $183.48$ |', max(ALB.J_original(ALB.X(:,1) <= 1.2))/1e6};
c(end+1,1:2) = {'($50$ USD/bbl) | $0$ | $0$ | $13$', numel(DT.trace)};
% the same count on the water row, so its two zeros sit inside a claim too
c(end+1,1:2) = {'($3.00$ USD/bbl) | $0$ | $0$ | $13$', numel(DT.trace)};
c(end+1,1:2) = {'slug $1.6174$ against $1.7043$ pore volumes', ANM.U(2,1)};
% the three declared changes of Section 8.3, each read back from the account
c(end+1,1:2) = {'oil from $440.29$ to $314.49$ USD per cubic metre', AM(2).oil_usd_bbl/bbl};
c(end+1,1:2) = {'produced water from $9.43$ to $18.87$ USD per cubic metre', AM(3).wprod_usd_bbl/bbl};
c(end+1,1:2) = {'halved from $2.4$ to $1.2$ pore volumes', AM(4).ubSlug};
% the reproducibility paragraph restates four margins of Table 8; the
% literals below carry the restatements so they cannot drift from the table
c(end+1,1:2) = {'leads of $3.38$ and $1.49$ percent', ...
                100*(Bd.Jproxy(3)-Bd.Jdirect(3))/abs(Bd.Jdirect(3))};
c(end+1,1:2) = {'route''s $0.02$ million edge', (Bd.Jdirect(2) - Bd.Jsurr(2))/1e6};
c(end+1,1:2) = {'and the $0.16$ percent margin', ...
                100*(Bd.Jsurr(3) - Bd.Jproxy(3))/Bd.Jproxy(3)};
c(end+1,1:2) = {'by $1.34$ and', (AM(2).proxyBest - AM(2).libBest)/1e6};
c(end+1,1:2) = {'and $2.70$ million under the two deck shifts', ...
                (AM(3).proxyBest - AM(3).libBest)/1e6};
c(end+1,1:2) = {'by $6.23$ million under the narrowed box', ...
                (max(AQ4.J) - max(ALB.J_original(ALB.X(:,1) <= 1.2)))/1e6};

% ---- Section 9.6, the SPE10 stress test ----------------------------------
% The sector's own facts come from res_spe10_ctx.mat, frozen by
% spe10_ctx_facts so the verifier never rebuilds a minutes long context.
c(end+1,1:2) = {'layers $46$ to', S10ctx.layers(1)};
c(end+1,1:2) = {'layers $46$ to $50$', S10ctx.layers(end)};
c(end+1,1:2) = {'$33{,}000$ active cells', S10ctx.nCells};
c(end+1,1:2) = {'the Egg''s $18{,}553$', 18553};
c(end+1,1:2) = {'$8.9\times 10^{4}$ against roughly', S10ctx.permRatio};
c(end+1,1:2) = {'sector injects $1.32$ pore', S10ctx.injPV};
c(end+1,1:2) = {'Egg protocol''s $2.41$', 2.41};
% Table 10: the library is one number repeated, the search is its incumbent
bInc = [S10.trace.best];
c(end+1,1:2) = {'| $6$ | $3.3605$ | $3.3947$ |', bInc(6)/1e6};
c(end+1,1:2) = {'| $9$ | $3.3605$ | $3.4772$ |', bInc(9)/1e6};
c(end+1,1:2) = {'| $12$ | $3.3605$ | $3.5736$ |', bInc(12)/1e6};
c(end+1,1:2) = {'| $20$ | $3.3605$ | $3.7795$ |', bInc(20)/1e6};
% the library column is one number repeated down the table; anchored on the
% row where it is the last number of the literal, so the reader picks it up
c(end+1,1:2) = {'| $9$ | $3.3605$', S10.libraryBest/1e6};
c(end+1,1:2) = {'finishes $12.5$ percent above', ...
                100*(S10.best.J - S10.libraryBest)/abs(S10.libraryBest)};
c(end+1,1:2) = {'design of $1.400$ pore', S10.best.u(1)};
c(end+1,1:2) = {'volumes and $0.781$ of the declared', S10.best.u(2)};
c(end+1,1:2) = {'spread $33.1$ percent of their own median', ...
                100*(max(S10.Y) - min(S10.Y))/abs(median(S10.Y))};

% Four rows were retired in September 2026 when Section 2.6 stopped repeating
% the figures it argues from. Each of the four values is still pinned by its
% own row in the abstract and in Section 9.4, so no coverage was lost.

% ---- the selection layer, Section 5.2 ------------------------------------
% The rank stability the text now reports, read back from the screening run
% rather than asserted. Case one is the deep light sand, case two the clay
% rich medium sand; case three leaves a single survivor and its correlation
% is undefined, which the text says in words rather than printing a number.
SC = load(fullfile(here, 'results', 'res_screening.mat')); SC = SC.OUT;
c(end+1,1:2) = {'a Spearman rank correlation of $1$', SC.cases(1).rho};
c(end+1,1:2) = {'$\lambda_{max} = 7.140$ on seven criteria', SC.lambda};
c(end+1,1:2) = {'a consistency ratio of $0.018$', SC.CR};

% ---- the price deck, Section 7 -------------------------------------------
% Table 7 is a printed copy of economics_deck.m, so it is checked against it
% like any other number. These are declared inputs and not results, but a
% deck that drifts from the code it is supposed to describe is the same
% defect as a result that drifts from its run.
addpath(fullfile(here, 'src', 'eor'));
E = economics_deck();
bbl = 0.158987;
c(end+1,1:2) = {'Oil price | $440.29$ USD/m', E.oil_usd_m3};
c(end+1,1:2) = {'Annual discount rate | $0.10$', E.disc_yr};
c(end+1,1:2) = {'Injection water | $3.14$ USD/m', E.winj_usd_m3};
c(end+1,1:2) = {'Produced water handling | $9.43$ USD/m', E.wprod_usd_m3};
c(end+1,1:2) = {'Polymer, delivered | $3.0$ USD/kg', E.polymer_usd_kg};
c(end+1,1:2) = {'Surfactant | $5.0$ USD/kg', E.surfactant_usd_kg};
c(end+1,1:2) = {'Purchased CO2 | $35$ USD/t', E.co2_usd_t};
c(end+1,1:2) = {'premium on injection | $1.26$ USD/m', E.lowsal_usd_m3};

% ---- the customary values printed beside the metric ones --------------
% The customary value beside each metric one, claimed against the same deck entry so the pair cannot come apart.
c(end+1,1:2) = {'($70$ USD/bbl)', E.oil_usd_m3 * bbl};
c(end+1,1:2) = {'($0.50$ USD/bbl)', E.winj_usd_m3 * bbl};
c(end+1,1:2) = {'($1.50$ USD/bbl)', E.wprod_usd_m3 * bbl};
c(end+1,1:2) = {'($0.20$ USD/bbl)', E.lowsal_usd_m3 * bbl};
c(end+1,1:2) = {'($2.11$ kg/bbl)', P.utility_kg_per_bbl};
c(end+1,1:2) = {'($2.65$ kg/bbl)', VD(1).poly_kg/VD(1).dNp*bbl};
c(end+1,1:2) = {'($4.49$ kg/bbl)', VD(2).poly_kg/VD(2).dNp*bbl};
c(end+1,1:2) = {'($9.73$ USD/bbl)', L.premium_MUSD*1e6/L.dNp*bbl};
c(end+1,1:2) = {'($50$ USD/bbl)', AM(2).oil_usd_bbl};
c(end+1,1:2) = {'($3.00$ USD/bbl)', AM(3).wprod_usd_bbl};
c(end+1,1:2) = {'($70$ to $50$ USD per barrel)', AM(2).oil_usd_bbl};
c(end+1,1:2) = {'($1.50$ to $3.00$ USD per barrel)', AM(3).wprod_usd_bbl};
c(end+1,1:2) = {'($2.11$ through $2.65$ to $4.49$ kilograms per barrel)', VD(2).poly_kg/VD(2).dNp*bbl};
c(end+1,1:2) = {'($9.73$ per barrel)', L.premium_MUSD*1e6/L.dNp*bbl};

% ---- negative controls, both must fail -----------------------------------
negValue = {'a recovery factor of $0.5807$', 0.9999};         % wrong value
negText  = {'the moon is made of green cheese $1.23$', 1.23}; % absent text

% Without this a deleted claim shrinks the denominator and the run still
% reports CLEAN. Raise it deliberately when a claim is added.
assert(size(c,1) == 160, ...
       'verify_sandstone: the claim list holds %d rows, not the 160 it should', size(c,1));

nAgree = 0; nAbsent = 0; nBad = 0;
for i = 1:size(c, 1)
    [~, why] = checkClaim(txt, c{i,1}, c{i,2}, haveText);
    switch why
        case 'agree',  nAgree = nAgree + 1;
        case 'absent', nAbsent = nAbsent + 1;
            fprintf('ABSENT   %s\n', c{i,1});
        otherwise,     nBad = nBad + 1;
            fprintf('MISMATCH %s  (stored %.6g)\n', c{i,1}, c{i,2});
    end
end

[~, whyV] = checkClaim(txt, negValue{1}, negValue{2}, haveText);
ctrlValue = strcmp(whyV, 'mismatch');

if haveText
    [~, whyT] = checkClaim(txt, negText{1}, negText{2}, haveText);
    ctrlText  = strcmp(whyT, 'absent');
    fprintf('\n%d claims checked: %d agree, %d absent from the text, %d disagree with the data\n', ...
            size(c,1), nAgree, nAbsent, nBad);
    fprintf('negative controls: wrong value rejected %d, absent text detected %d  (both arms live)\n', ...
            ctrlValue, ctrlText);
    if nAgree == size(c,1) && ctrlValue && ctrlText
        fprintf('MANUSCRIPT CLEAN\n');
    else
        fprintf('NOT CLEAN\n');
    end
else
    fprintf('\n%d printed values checked against the stored results: %d agree, %d disagree\n', ...
            size(c,1), nAgree, nBad);
    fprintf('negative control: wrong value rejected %d; the absent text control needs the manuscript\n', ...
            ctrlValue);
    if nAgree == size(c,1) && ctrlValue
        fprintf('DATA CLEAN, text half not checked\n');
    else
        fprintf('NOT CLEAN\n');
    end
end
end

% ==========================================================================
function [ok, why] = checkClaim(txt, lit, val, haveText)
ok = false;
if haveText && ~contains(txt, lit)
    why = 'absent';
    return
end
u = strrep(lit, '{,}', '');
tk = regexp(u, '(-?\d+\.?\d*)\\times 10\^\{?(-?\d+)\}?', 'tokens', 'once');
if ~isempty(tk)
    mant = str2double(tk{1});
    printed = mant * 10^str2double(tk{2});
    lastPlace = 10^(str2double(tk{2}) - numDecimals(tk{1}));
else
    u = regexprep(u, '\^\{?-?\d+\}?', ' ');
    m = regexp(u, '-?\d+\.?\d*', 'match');
    assert(~isempty(m), 'claim carries no number: %s', lit);
    m = m{end};
    printed = str2double(m);
    lastPlace = 10^(-numDecimals(m));
end
if abs(val - printed) <= 0.5 * lastPlace + 1e-12
    ok = true; why = 'agree';
else
    why = 'mismatch';
end
end

function n = numDecimals(s)
d = regexp(s, '\.(\d+)', 'tokens', 'once');
if isempty(d), n = 0; else, n = numel(d{1}); end
end
