function run_lowsal_sens(k)
%RUN_LOWSAL_SENS  One case of the low salinity sensitivity study.
%
%   run_lowsal_sens(k) runs case k at full resolution on the base Egg
%   realization, through the same model and schedule as run_lowsal.m, and
%   saves results/res_lssens_<k>.mat with the rate histories.
%
%   Cases, each changing one declared input of lowsal_build:
%     0  reference of the model class: formation water injected, no effect
%     1  base case of the paper: Sor reduction 0.05, water curve factor 0.9
%     2  Sor reduction 0.025
%     3  Sor reduction 0.075
%     4  water curve factor 0.8
%     5  water curve factor 1.0 (residual oil reduction only)
%     6  Sor reduction 0 (water curve factor only)
%     7  base case with the low salinity curves fully reached only below
%        1.75 kg/m3 and the high salinity curves kept above 5 kg/m3
%     8  base case with low salinity injection started after about one pore
%        volume of formation water injection (day 1,500)
%
%   Added for the revision of December 2026. Every case is run in the same
%   MATLAB release so that the cases are comparable with one another; the
%   analysis script lssens_analyze.m also compares cases 0 and 1 with the
%   stored results of run_lowsal.m.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

names = {'reference', 'base', 'dSor 0.025', 'dSor 0.075', 'factor 0.8', ...
         'factor 1.0', 'dSor 0', 'threshold 5 kg/m3', 'start day 1500'};
ovrs  = {struct(), struct(), struct('dSor', 0.025), struct('dSor', 0.075), ...
         struct('fwEnd', 0.8), struct('fwEnd', 1.0), struct('dSor', 0), ...
         struct('cTh', 5), struct()};
assert(k >= 0 && k <= 8, 'run_lowsal_sens: case index 0 to 8');
name = names{k+1}; ovr = ovrs{k+1};

nth = str2double(getenv('LSSENS_THREADS'));
if ~isnan(nth) && nth >= 1, maxNumCompThreads(nth); end
smoke = ~isempty(getenv('LSSENS_SMOKE'));

% MRST keeps the absolute path of its data folder in a settings file. If the
% package has been moved, that path is stale and the Egg data are not found;
% point it at the copy inside this package before the model is built.
run(fullfile(mrst_root(), 'startup.m'));
dataDir = fullfile(mrst_root(), 'core', 'examples', 'data');
if ~strcmpi(mrstDataDirectory(), dataDir), mrstDataDirectory(dataDir); end

[model, state0p, W0, isProd, inj, P] = lowsal_build('ls', 0, ovr);
day = 86400;
tc = TestCase('egg_wo');
sched = tc.schedule;
if smoke
    sched.step.val = sched.step.val(1:4);
    sched.step.control = sched.step.control(1:4);
end
dt = sched.step.val;
nT = numel(dt);
tEdge = cumsum(dt);
pv = model.operators.pv;
OOIP = sum(pv .* (1 - state0p.s(:,1)));
E = economics_deck();
nls = NonLinearSolver('useRelaxation', true);

% wells: formation water (high salinity) and low salinity injection
Wh = W0;
for i = 1:numel(Wh), Wh(i).cp = P.cHS; Wh(i).cs = 0; end
Wl = Wh;
for i = inj(:)', Wl(i).cp = P.cLS; end

tStart = 0;
if k == 8, tStart = 1500 * day; end
if smoke && k == 8, tStart = tEdge(2); end
isLS = false(nT, 1);
if k > 0
    % a step injects low salinity water if it begins at or after tStart
    tBeg = [0; tEdge(1:end-1)];
    isLS = tBeg >= tStart - 1;
end
sched.control = struct('W', {Wh, Wl});
if isfield(tc.schedule.control, 'bc')
    [sched.control.bc] = deal(tc.schedule.control(1).bc);
end
if isfield(tc.schedule.control, 'src')
    [sched.control.src] = deal(tc.schedule.control(1).src);
end
sched.step.control = 1 + double(isLS);

fprintf('=== LOW SALINITY SENSITIVITY, CASE %d: %s ===\n', k, name);
fprintf('inputs: cHS %g, cLS %g, cTh %g kg/m3, dSor %.3f, factor %.2f, start day %.0f\n', ...
        P.cHS, P.cLS, P.cTh, P.dSor, P.fwEnd, tStart/day);
fprintf('MATLAB %s, %d threads, %d steps\n', version, maxNumCompThreads, nT);
t0 = tic;
ws = simulateScheduleAD(state0p, model, sched, 'NonLinearSolver', nls);
qo = zeros(nT,1); qw = zeros(nT,1); qwi = zeros(nT,1);
for kk = 1:nT
    qo(kk)  = -sum([ws{kk}(isProd).qOs]);
    qw(kk)  = -sum([ws{kk}(isProd).qWs]);
    qwi(kk) =  sum([ws{kk}(~isProd).qWs]);
end
Np = sum(qo .* dt);
[npvRaw, ~] = npv_from_rates(tEdge, qo, qwi, qw, zeros(nT,1), E);
yr = 365.25 * day;
disc = exp(-E.disc_yr * (tEdge - dt/2) / yr);
costPrem = E.lowsal_usd_m3 * sum(qwi .* dt .* disc .* double(isLS));

R = struct();
R.k = k; R.name = name; R.P = P; R.ovr = ovr; R.E = E;
R.tStart_day = tStart / day; R.isLS = isLS;
R.Np = Np; R.OOIP = OOIP; R.RF = Np / OOIP;
R.npv = npvRaw - costPrem; R.premium_MUSD = costPrem / 1e6;
R.qo = qo; R.qw = qw; R.qwi = qwi; R.dt = dt;
R.walltime_min = toc(t0) / 60;
R.matlab = version; R.threads = maxNumCompThreads; R.smoke = smoke;
out = fullfile(here, 'results', sprintf('res_lssens_%d.mat', k));
if smoke, out = fullfile(here, 'results', sprintf('res_lssens_smoke_%d.mat', k)); end
save(out, '-v7', 'R');
fprintf('Np %.6f m3, RF %.6f, NPV %.6f MUSD, premium %.4f MUSD (%.1f min)\n', ...
        Np, R.RF, R.npv/1e6, R.premium_MUSD, R.walltime_min);
fprintf('Saved: %s\n', out);
end
