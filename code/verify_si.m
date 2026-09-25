function verify_si()
%VERIFY_SI  The closed loop between the supplement and the runs.
%
%   Sibling of verify_sandstone.m for supplement_sandstone.md: every number
%   printed in the supplement is paired with the expression that reads it
%   back from results/*.mat, from the stored probe logs, or from the source
%   functions that declare the study's inputs (polymer_description.m and
%   economics_deck.m), so a declared parameter quoted in prose cannot drift
%   from the code that uses it. Same two-sided check, same half-unit
%   tolerance, same two live negative controls as the manuscript verifier.
%
%   The supplement source is supplement_sandstone.md one level above this
%   package, or wherever the SANDSTONE_SI environment variable points.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(fullfile(here, 'src', 'eor'));

md = getenv('SANDSTONE_SI');
if isempty(md)
    % inside the package the text sits in source/supplement.md; in the
    % working folder it is supplement_sandstone.md one level up
    cand = {fullfile(fileparts(here), 'source', 'supplement.md'), ...
            fullfile(fileparts(here), 'supplement_sandstone.md')};
    md = cand{1};
    for k = 1:numel(cand)
        if exist(cand{k}, 'file') == 2, md = cand{k}; break; end
    end
end
% the public repository holds no supplement text while the article is under
% review; without it the data half still runs
haveText = exist(md, 'file') == 2;
if haveText
    fid = fopen(md, 'r', 'n', 'UTF-8');
    txt = fread(fid, '*char')';
    fclose(fid);
else
    txt = '';
    fprintf(['No supplement text at %s.\n' ...
             'Checking the data half only: every printed value against the stored results.\n\n'], md);
end

B0 = load(fullfile(here, 'results', 'res_baseline.mat'));     B0 = B0.R;
B  = load(fullfile(here, 'results', 'res_baseline_opt.mat')); B = B.R;
P  = load(fullfile(here, 'results', 'res_polymer.mat'));      P = P.R;
L  = load(fullfile(here, 'results', 'res_lowsal.mat'));       L = L.R;
C  = load(fullfile(here, 'results', 'res_combo.mat'));        C = C.R;
NP = load(fullfile(here, 'results', 'res_npv_polymer.mat'));  NP = NP.R;
Bd = load(fullfile(here, 'results', 'res_budget.mat'));       Bd = Bd.R;
LH = load(fullfile(here, 'results', 'res_lhs.mat'));
DT = load(fullfile(here, 'results', 'res_direct.mat'));
PX = load(fullfile(here, 'results', 'res_proxy_setup.mat'));  pxy = PX.pxy;
V  = load(fullfile(here, 'results', 'res_linsolver.mat'));    V = V.V;
EN = load(fullfile(here, 'results', 'res_ensemble.mat'));     EN = EN.R;
S10c = load(fullfile(here, 'results', 'res_spe10_ctx.mat'));
LEDs = load(fullfile(here, 'results', 'spe10_call_ledger.mat'));
nLED = numel(LEDs.LED);
% the amortization account and its reproducibility measurement (S2.5)
AM  = load(fullfile(here, 'results', 'res_amortize.mat'));     AM = AM.A;
ALB = load(fullfile(here, 'results', 'res_amortize_lib.mat')); ALB = ALB.R;
AQ4 = load(fullfile(here, 'results', 'res_amortize_q4.mat'));  AQ4 = AQ4.R;
DET2 = load(fullfile(here, 'results', 'res_determinism.mat')); DET2 = DET2.R;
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

% the parallel verification ledgers; w4 never converged and has no file
wk = [1 2 3 5 6 7];
secs = zeros(1, 6); Jl = zeros(1, 6);
for i = 1:6
    S = load(fullfile(here, 'results', sprintf('ledger_w%d.mat', wk(i))));
    f = fieldnames(S); Li = S.(f{1});
    secs(i) = Li(1).secs; Jl(i) = Li(1).J;
    if i == 1, nsteps23 = Li(1).nsteps; end
end

% the declared inputs, read from their single sources
PD = struct(); [~, PD] = polymer_description(struct());
E  = economics_deck();
bbl = 0.158987;

% the probe logs, read the way a reader would
bis = fileread(fullfile(here, 'results', 'sp_bisect.log'));
tk  = regexp(bis, 'LEG 3 FAILED after ([\d.]+) min', 'tokens', 'once');
legMin = str2double(tk{1});
newt = fileread(fullfile(here, 'results', 'sp_newton.log'));
tk   = regexp(newt, 'two smallest singular values: ([\d.eE+-]+), ([\d.eE+-]+)', 'tokens', 'once');
sigMax = max(str2double(tk{1}), str2double(tk{2}));
tk   = regexp(newt, 'matrix (\d+)x\d+', 'tokens', 'once');
matN = str2double(tk{1});

c = {};
% ---- S1 setup --------------------------------------------------------------
c(end+1,1:2) = {'$18{,}553$ active cells', B0.ncell};
c(end+1,1:2) = {'pore volume of the initial state is $9.499\times 10^{5}$ m$^3$', B0.PV};
c(end+1,1:2) = {'place is $8.549\times 10^{5}$ m$^3$.', B0.OOIP};
c(end+1,1:2) = {'own: $123$ steps', B0.nstep};
c(end+1,1:2) = {'$123$ steps over $3{,}600$ days', B0.days};
c(end+1,1:2) = {'$23$ steps over the same horizon', nsteps23};
c(end+1,1:2) = {'concentration $3.0$ kg/m$^3$, water viscosity multiplier $20$ at', PD.muMult};
c(end+1,1:2) = {'maximum $50\times 10^{-6}$ kg per kg rock', PD.adsMax};
c(end+1,1:2) = {'slope $10$ m$^3$/kg, rock grain density $2{,}650$ kg/m$^3$, dead pore space $0.05$, residual', PD.dps};
c(end+1,1:2) = {'slope $10$ m', PD.bLang};
c(end+1,1:2) = {'density $2{,}650$ kg', PD.rhoRock};
c(end+1,1:2) = {'resistance factor $1.3$, Todd Longstaff mixing parameter $1.0$.', PD.mixPar};
c(end+1,1:2) = {'resistance factor $1.3$,', PD.rrf};
c(end+1,1:2) = {'($70$ USD/bbl), annual discount', E.oil_usd_m3*bbl};
c(end+1,1:2) = {'produced water handling $9.43$ USD/m$^3$ ($1.50$ USD/bbl), HPAM', E.wprod_usd_m3*bbl};
c(end+1,1:2) = {'rate $0.10$, injection', E.disc_yr};
c(end+1,1:2) = {'($0.50$ USD/bbl), produced water handling', E.winj_usd_m3*bbl};
c(end+1,1:2) = {'delivered $3.0$ USD/kg, surfactant $5.0$ USD/kg, purchased CO2 $35$ USD/t', E.co2_usd_t};
c(end+1,1:2) = {'delivered $3.0$ USD', E.polymer_usd_kg};
c(end+1,1:2) = {'surfactant $5.0$ USD', E.surfactant_usd_kg};
c(end+1,1:2) = {'($0.20$ USD/bbl) on injection', E.lowsal_usd_m3*bbl};
c(end+1,1:2) = {'direct solve $125.7$ s', V.tDirect};
% ---- S2 the equal budget experiment ---------------------------------------
c(end+1,1:2) = {'; $20$ streamtubes', pxy.nTube};
c(end+1,1:2) = {'budgets, $5$ then $8$ designs', Bd.nTrList(2)};
c(end+1,1:2) = {'budgets, $5$ then', Bd.nTrList(1)};
c(end+1,1:2) = {'VER_CAP` $= 3$ nominees', Bd.VER_CAP};
c(end+1,1:2) = {'worth $191{,}725{,}445$ USD, drawn with no optimization', max(Bd.Y)};
c(end+1,1:2) = {'$191{,}613{,}863$ USD. It never beats', Bd.Jdirect_best};
c(end+1,1:2) = {'starts at $(1.4, 0.5625, 0.5)$', DT.trace(1).u(3)};
c(end+1,1:2) = {'starts at $(1.4, 0.5625,', DT.trace(1).u(2)};
c(end+1,1:2) = {'starts at $(1.4,', DT.trace(1).u(1)};
c(end+1,1:2) = {'$(1.40, 0.5625, 0)$, worth', Bd.uDirect(3)};
c(end+1,1:2) = {'full concentration $(2.4, 1.0, 0)$', Bd.U(4,3)};
c(end+1,1:2) = {'full concentration $(2.4, 1.0', Bd.U(4,2)};
c(end+1,1:2) = {'full concentration $(2.4', Bd.U(4,1)};
c(end+1,1:2) = {'individual runs $1{,}674$ to $2{,}077$ s', max(secs)};
c(end+1,1:2) = {'individual runs $1{,}674$ to', min(secs)};
c(end+1,1:2) = {'reference baseline $19.4$ s', B0.walltime_s};
c(end+1,1:2) = {'optimized baseline $35.1$ min', B.walltime_min};
c(end+1,1:2) = {'polymer slug $53.0$ min', P.walltime_min};
c(end+1,1:2) = {'low salinity $76.0$ min', L.walltime_min};
c(end+1,1:2) = {'combination $42.5$ min', C.walltime_min};
c(end+1,1:2) = {'proxy table $64.9$ min', NP.walltime_min};
% the Latin hypercube library, row by row; the last number of each row is J
c(end+1,1:2) = {'| 1 | $1.6041$ | $0.9657$ | $0.2970$ | $188{,}586{,}910$ |', LH.Y(1)};
c(end+1,1:2) = {'| 2 | $1.5940$ | $0.2274$ | $0.0775$ | $186{,}891{,}460$ |', LH.Y(2)};
c(end+1,1:2) = {'| 3 | $1.3665$ | $0.6557$ | $0.9939$ | $178{,}659{,}912$ |', LH.Y(3)};
c(end+1,1:2) = {'| 4 | $0.4425$ | $0.3830$ | $0.4895$ | $176{,}477{,}349$ |', LH.Y(4)};
c(end+1,1:2) = {'| 5 | $1.0364$ | $0.4720$ | $0.6598$ | $182{,}206{,}285$ |', LH.Y(5)};
c(end+1,1:2) = {'| 6 | $2.0367$ | $0.5457$ | $0.1922$ | $191{,}725{,}445$ |', LH.Y(6)};
c(end+1,1:2) = {'| 7 | $2.2608$ | $0.7642$ | $0.7088$ | $182{,}321{,}140$ |', LH.Y(7)};
c(end+1,1:2) = {'| 8 | $0.9050$ | $0.8335$ | $0.8196$ | $180{,}024{,}736$ |', LH.Y(8)};
c(end+1,1:2) = {'| 9 | $1.8864$ | $0.1849$ | $0.5045$ | $180{,}262{,}877$ |', LH.Y(9)};
c(end+1,1:2) = {'| 10 | $0.6582$ | $0.6010$ | $0.3325$ | $183{,}476{,}858$ |', LH.Y(10)};
% the verification ledger, row by row; the last number of each row is wall s
c(end+1,1:2) = {'| w1 | proxy | $2.4$ | $0.625$ | $0$ | $193{,}285{,}186$ | $568{,}074$ | $2{,}096{,}470$ | $1{,}720$ |', secs(1)};
c(end+1,1:2) = {'| w2 | proxy | $2.0522$ | $0.625$ | $0$ | $193{,}183{,}647$ | $568{,}372$ | $1{,}910{,}880$ | $1{,}816$ |', secs(2)};
c(end+1,1:2) = {'| w3 | proxy | $1.7043$ | $0.625$ | $0$ | $192{,}400{,}869$ | $567{,}171$ | $1{,}624{,}025$ | $1{,}890$ |', secs(3)};
c(end+1,1:2) = {'| w4 | surr(5) | $2.4$ | $1.0$ | $0$ | not converged', Bd.U(4,3)};
c(end+1,1:2) = {'| w5 | surr(5) | $2.4$ | $0.8618$ | $0$ | $190{,}163{,}259$ | $571{,}052$ | $2{,}434{,}324$ | $1{,}674$ |', secs(4)};
c(end+1,1:2) = {'| w6 | surr(8) | $2.4$ | $0.5855$ | $0$ | $193{,}592{,}394$ | $567{,}410$ | $2{,}035{,}152$ | $1{,}821$ |', secs(5)};
c(end+1,1:2) = {'| w7 | surr(8) | $2.4$ | $0.4474$ | $0$ | $192{,}417{,}212$ | $560{,}004$ | $1{,}799{,}274$ | $2{,}077$ |', secs(6)};
% and each converged row's objective, checked as its own value
c(end+1,1:2) = {'| w1 | proxy | $2.4$ | $0.625$ | $0$ | $193{,}285{,}186$', Jl(1)};
c(end+1,1:2) = {'| w2 | proxy | $2.0522$ | $0.625$ | $0$ | $193{,}183{,}647$', Jl(2)};
c(end+1,1:2) = {'| w3 | proxy | $1.7043$ | $0.625$ | $0$ | $192{,}400{,}869$', Jl(3)};
c(end+1,1:2) = {'| w5 | surr(5) | $2.4$ | $0.8618$ | $0$ | $190{,}163{,}259$', Jl(4)};
c(end+1,1:2) = {'| w6 | surr(8) | $2.4$ | $0.5855$ | $0$ | $193{,}592{,}394$', Jl(5)};
c(end+1,1:2) = {'| w7 | surr(8) | $2.4$ | $0.4474$ | $0$ | $192{,}417{,}212$', Jl(6)};
% ---- S3 the diagnosis chain ------------------------------------------------
c(end+1,1:2) = {'after $6.0$ min', legMin};
c(end+1,1:2) = {'exactly $0$ and $0$:', sigMax};
c(end+1,1:2) = {'The assembled matrix is $74{,}248', matN};
% ---- S4 the pipeline table, wall clock column ------------------------------
c(end+1,1:2) = {'| 2 | `run_baseline.m` | `res_baseline.mat` | packed suite run | $19.4$ s |', B0.walltime_s};
c(end+1,1:2) = {'| 3 | `run_baseline_opt.m` | `res_baseline_opt.mat` | stage 2 | $35.1$ min |', B.walltime_min};
c(end+1,1:2) = {'| 4 | `run_polymer.m` | `res_polymer.mat` | stage 3 | $53.0$ min |', P.walltime_min};
c(end+1,1:2) = {'| 5 | `run_lowsal.m` | `res_lowsal.mat` | stage 3 | $76.0$ min |', L.walltime_min};
c(end+1,1:2) = {'| 6 | `run_combo.m` | `res_combo.mat` | stages 4, 5 | $42.5$ min |', C.walltime_min};
c(end+1,1:2) = {'| 7 | `run_npv_polymer.m` | `res_npv_polymer.mat` | stages 3, 4, proxy | $64.9$ min |', NP.walltime_min};

% ---- S1.5, the ensemble members and the SPE10 sector ------------------------
c(end+1,1:2) = {'Upper Ness layers $46$ to', S10c.layers(1)};
c(end+1,1:2) = {'layers $46$ to $50$ over', S10c.layers(end)};
c(end+1,1:2) = {'window, $33{,}000$', S10c.nCells};
% ---- S4.2, the two new pipeline stages with stored wall clocks --------------
c(end+1,1:2) = {'ten members on four workers, $27.4$ h', EN.walltime_total_h};
c(end+1,1:2) = {'$30$ calls on the ledger', nLED};

% ---- S2.5, the amortization account and reproducibility --------------------
% the three regimes table, one claim per printed cell
c(end+1,1:2) = {'one | $4.5\times 10^{-11}$ relative', DET2.rel_serial};
c(end+1,1:2) = {'three | $0.090$ percent', 100*median(relPP)};
c(end+1,1:2) = {'$0.090$ percent | $0.117$ percent', 100*max(relPP)};
c(end+1,1:2) = {'ten | $0.146$ percent', 100*median(ALB.relDiff)};
c(end+1,1:2) = {'$0.146$ percent | $0.958$ percent', 100*max(ALB.relDiff)};
% the worst deviator, retested serially
c(end+1,1:2) = {'rebuild, slug $0.4425$ pore', DET2.u(1)};
c(end+1,1:2) = {'serial rerun returned $176.4773$ MUSD', DET2.J_serial/1e6};
c(end+1,1:2) = {'pool returned $174.7875$', DET2.J_parallel/1e6};
% the account table; the last number of each literal is the one verified
c(end+1,1:2) = {'USD/bbl) | $0$ | $0$ | $13$ | $135.0671$', AM(2).proxyBest/1e6};
c(end+1,1:2) = {'| $135.0671$ | $133.7319$ |', AM(2).libBest/1e6};
c(end+1,1:2) = {'$13$ | $189.9207$', AM(3).proxyBest/1e6};
c(end+1,1:2) = {'| $189.9207$ | $187.2166$ |', AM(3).libBest/1e6};
c(end+1,1:2) = {'volumes | $3$ | $0$ | $13$ | $189.7112$', max(AQ4.J)/1e6};
c(end+1,1:2) = {'| $189.7112$ | $183.4769$ |', max(ALB.J_original(ALB.X(:,1) <= 1.2))/1e6};
c(end+1,1:2) = {'$50$ USD/bbl) | $0$ | $0$ | $13$', numel(DT.trace)};
% the two deck spans the line wrap separates from their manuscript literals
c(end+1,1:2) = {'$18.87$ USD per cubic metre ($1.50$', E.wprod_usd_m3*bbl};
c(end+1,1:2) = {'$3.00$ USD per barrel), and the slug', AM(3).wprod_usd_bbl};
% the resolution fact behind the proxy's zeros; both designs verified
c(end+1,1:2) = {'identically, $192.1757$ MUSD each', ANM.J(1)/1e6};
c(end+1,1:2) = {'prices them identically, $192.1757$', ANM.J(2)/1e6};
c(end+1,1:2) = {'slug $1.6174$ against $1.7043$', ANM.U(2,1)};
% the Q4 nominee table, row by row
c(end+1,1:2) = {'| $1.2000$ | $0.6250$ | $189.7112$ |', AQ4.J(1)/1e6};
c(end+1,1:2) = {'| $1.2000$ | $1.0000$ | $181.5780$ |', AQ4.J(2)/1e6};
c(end+1,1:2) = {'| $1.0609$ | $0.6250$ | $188.7141$ |', AQ4.J(3)/1e6};

% ---- negative controls, both must fail -------------------------------------
negValue = {'reference baseline $19.4$ s', 999};                 % wrong value
negText  = {'the moon is made of green cheese $9.87$', 9.87};    % absent text

% Without this a deleted claim shrinks the denominator and the run still
% reports CLEAN. Raise it deliberately when a claim is added.
assert(size(c,1) == 103, ...
       'verify_si: the claim list holds %d rows, not the 103 it should', size(c,1));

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
        fprintf('SUPPLEMENT CLEAN\n');
    else
        fprintf('NOT CLEAN\n');
    end
else
    fprintf('\n%d printed values checked against the stored results: %d agree, %d disagree\n', ...
            size(c,1), nAgree, nBad);
    fprintf('negative control: wrong value rejected %d; the absent text control needs the supplement\n', ...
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
