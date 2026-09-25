function run_fast_design()
%RUN_FAST_DESIGN  The five minute loop: proxy search, one verification.
%
%   The workflow the article's Section 8 calls the physics proxy route, made
%   operational:
%
%     1. build or load the proxy            (seconds, one pressure solve)
%     2. calibrate its knobs against every  (seconds, no new simulation)
%        full resolution run already stored
%     3. sweep the whole design space       (milliseconds per design)
%     4. print the ranked candidates and the proxy's own error against the
%        stored full runs, so its trustworthiness is measured, not assumed
%
%   The proxy never reports a result. The design it ranks first is the one
%   to pass to run_polymer or its siblings for the single full resolution
%   verification, and only that verified number enters the article.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

t0 = tic;
pfile = fullfile(here, 'results', 'res_proxy_setup.mat');
if exist(pfile, 'file')
    L = load(pfile); pxy = L.pxy;
    fprintf('proxy loaded from results/res_proxy_setup.mat\n');
else
    pxy = bl_proxy_setup();
end

% ---- calibrate against whatever full resolution truth exists -------------
truth = struct('name', {}, 'design', {}, 'RF', {});
bfile = fullfile(here, 'results', 'res_baseline_opt.mat');
if exist(bfile, 'file')
    B = load(bfile);
    truth(end+1) = struct('name', 'waterflood reference', ...
        'design', struct('mode', 'water', 'slugPV', 0, 'cfrac', 0, ...
                         'tD_end', 2.41), ...
        'RF', B.R.RFref);
end
pfileP = fullfile(here, 'results', 'res_polymer.mat');
if exist(pfileP, 'file')
    Pm = load(pfileP);
    truth(end+1) = struct('name', 'polymer slug, first run', ...
        'design', struct('mode', 'polymer', 'slugPV', Pm.R.slugPV, ...
                         'cfrac', 1, 'tD_end', 2.41), ...
        'RF', Pm.R.RFpoly);
end
assert(~isempty(truth), 'run_fast_design: no full resolution runs to calibrate against');

% fit gammaChase to the stored truths by direct scan, seconds
gBest = pxy.gammaChase; errBest = inf;
for g = 0:0.02:1
    pxy.gammaChase = g;
    e = 0;
    for i = 1:numel(truth)
        o = bl_proxy(pxy, truth(i).design);
        e = e + (o.RF - truth(i).RF)^2;
    end
    if e < errBest, errBest = e; gBest = g; end
end
pxy.gammaChase = gBest;
fprintf('calibration: gammaChase %.2f; proxy against the stored full runs:\n', gBest);
for i = 1:numel(truth)
    o = bl_proxy(pxy, truth(i).design);
    fprintf('  %-28s proxy RF %.4f, full RF %.4f, error %+.2f%%\n', ...
            truth(i).name, o.RF, truth(i).RF, 100*(o.RF - truth(i).RF));
end
save(pfile, '-v7', 'pxy');

% ---- sweep the polymer design space, milliseconds per point --------------
slugs = 0.1:0.1:1.2;
concs = 0.25:0.25:1.0;
nS = numel(slugs); nC = numel(concs);
RF = zeros(nS, nC);
for a = 1:nS
    for b = 1:nC
        d = struct('mode', 'polymer', 'slugPV', slugs(a), ...
                   'cfrac', concs(b), 'tD_end', 2.41);
        o = bl_proxy(pxy, d);
        RF(a, b) = o.RF;
    end
end
w0 = bl_proxy(pxy, struct('mode','water','slugPV',0,'cfrac',0,'tD_end',2.41));

fprintf('\nproxy sweep, %d designs in %.2f s: incremental RF over waterflood, points\n', ...
        nS*nC, toc(t0));
fprintf('%8s', 'slug PV'); fprintf('  c=%.2f', concs); fprintf('\n');
for a = 1:nS
    fprintf('%8.1f', slugs(a)); fprintf('  %6.4f', RF(a,:) - w0.RF); fprintf('\n');
end
[~, ix] = max(RF(:)); [ia, ib] = ind2sub(size(RF), ix);
fprintf(['\nproxy nominee: slug %.1f PV at %.2f of the declared concentration;\n' ...
         'pass it to run_polymer for the one full resolution verification.\n'], ...
        slugs(ia), concs(ib));
save(fullfile(here, 'results', 'res_fast_design.mat'), '-v7', ...
     'slugs', 'concs', 'RF', 'w0', 'gBest');
fprintf('Saved: results/res_fast_design.mat  (%.2f s total)\n', toc(t0));
end
