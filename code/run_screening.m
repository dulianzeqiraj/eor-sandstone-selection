function run_screening()
%RUN_SCREENING  The selection layer end to end on three synthetic reservoirs.
%
%   Applies the criteria and graded scores of Section 2 of the paper to three
%   synthetic sandstone property vectors, chosen to land in the three branches
%   of the cascade: a deep light oil, a clay rich medium oil, and a shallow
%   heavy oil. The vectors are inputs of this demonstration, stated as such;
%   nothing here is a field claim. Prints the report and saves
%   results/res_screening.mat with the matrices behind Section 5.1 of the paper.
%
%   The AHP pairwise matrix below is the declared judgment of this work:
%   viscosity heaviest, then temperature, permeability, saturation, salinity,
%   gravity, depth. It is accepted only if its consistency ratio is below 0.1,
%   and the run aborts otherwise, so the printed weights cannot come from an
%   inconsistent judgment.

here = fileparts(mfilename('fullpath'));
cd(here);

C = eor_catalog();
crit = C.criteria;
nc = numel(crit);

% ---- the three synthetic property vectors --------------------------------
R = struct('name', {}, 'p', {});
R(end+1) = vec('S1 deep light sand', struct( ...
    'api', 34, 'visc', 2.5, 'so', 0.45, 'k', 150, 'T', 85, ...
    'tds', 80, 'hard', 1.5, 'depth', 2600, 'h', 25, 'na', 0.10, ...
    'clay', true, 'gyp', false, 'gasavail', true, 'salcontrast', true, ...
    'softwater', false));
R(end+1) = vec('S2 clay rich medium sand', struct( ...
    'api', 24, 'visc', 60, 'so', 0.55, 'k', 350, 'T', 62, ...
    'tds', 25, 'hard', 0.15, 'depth', 1500, 'h', 18, 'na', 0.50, ...
    'clay', true, 'gyp', false, 'gasavail', false, 'salcontrast', true, ...
    'softwater', true));
R(end+1) = vec('S3 shallow heavy sand', struct( ...
    'api', 14, 'visc', 8000, 'so', 0.60, 'k', 900, 'T', 40, ...
    'tds', 15, 'hard', 0.30, 'depth', 600, 'h', 22, 'na', 1.20, ...
    'clay', true, 'gyp', false, 'gasavail', false, 'salcontrast', false, ...
    'softwater', true));

% ---- weights: declared pairwise judgments, consistency enforced ----------
% order: visc T k so tds api depth
A = [1   2   3   3   4   5   6;
     1/2 1   2   2   3   4   5;
     1/3 1/2 1   2   2   3   4;
     1/3 1/2 1/2 1   2   2   3;
     1/4 1/3 1/2 1/2 1   2   2;
     1/5 1/4 1/3 1/2 1/2 1   2;
     1/6 1/5 1/4 1/3 1/2 1/2 1];
[w, CR, lam] = eor_ahp(A);
assert(CR < 0.1, 'run_screening: AHP judgments inconsistent, CR = %.3f', CR);
fprintf('=== SELECTION LAYER, SANDSTONE CATALOG ===\n');
fprintf('AHP weights (lambda_max = %.4f, CR = %.4f):\n', lam, CR);
for j = 1:nc, fprintf('  %-6s %.4f\n', crit{j}, w(j)); end

OUT = struct('criteria', {crit}, 'weights', w, 'CR', CR, 'lambda', lam, ...
             'A', A, 'cases', struct('name', {}, 'gate', {}, 'M', {}, ...
             'S', {}, 'topsis', {}, 'rho', {}, 'shortlist', {}));

for r = 1:numel(R)
    p = R(r).p;
    nm = numel(C.methods);
    gate = false(nm, 1);
    M = zeros(nm, nc);
    for i = 1:nm
        mth = C.methods(i);
        gate(i) = eval_gates(mth, p);
        for j = 1:nc
            M(i, j) = trap(mth.memb.(crit{j}), p.(crit{j}));
        end
    end
    S = double(gate) .* (M * w);
    Ct = eor_topsis(M .* repmat(double(gate), 1, nc), w);

    live = find(gate);
    rho = spearman(S(live), Ct(live));

    [~, order] = sort(S, 'descend');
    short = order(ismember(order, live));
    short = short(1:min(3, numel(short)));

    fprintf('\n--- %s ---\n', R(r).name);
    fprintf('%-28s %-6s %-8s %-8s\n', 'method', 'gate', 'score', 'topsis');
    for i = 1:nm
        fprintf('%-28s %-6s %-8.4f %-8.4f\n', C.methods(i).name, ...
                tern(gate(i), 'in', 'out'), S(i), Ct(i));
    end
    fprintf('rank correlation across aggregators (gated set): %.4f\n', rho);
    fprintf('shortlist:');
    for i = 1:numel(short), fprintf('  %s;', C.methods(short(i)).name); end
    fprintf('\n');

    OUT.cases(end+1) = struct('name', R(r).name, 'gate', gate, 'M', M, ...
        'S', S, 'topsis', Ct, 'rho', rho, 'shortlist', {char_join(C, short)});
end

% ---- sensitivity of the screening result to the property values ----------
% Each numerical property is changed by up to 10% in either direction, one
% at a time (201 values) and all together (the 2^10 combinations of -10% and
% +10%). Recorded: whether the set of methods that pass, or the shortlist,
% changes. Added for the revision of December 2026.
props = {'api', 'visc', 'so', 'k', 'T', 'tds', 'hard', 'depth', 'h', 'na'};
fac = linspace(0.9, 1.1, 201);
OUT.sens = struct('name', {}, 'one', {}, 'nCorners', {}, 'nGateSets', {}, ...
                  'nBaseGateSet', {}, 'nBaseShortlist', {});
fprintf('\n=== SENSITIVITY OF THE SCREENING RESULT, PROPERTIES +/-10%% ===\n');
for r = 1:numel(R)
    p0 = R(r).p;
    [g0, s0] = screen_one(C, p0, w, crit);
    fprintf('\n--- %s ---\n', R(r).name);
    one = struct('prop', {}, 'value', {}, 'factorNearest', {}, 'enter', {}, ...
                 'leave', {}, 'shortlist', {});
    for a = 1:numel(props)
        hit = [];
        for b = 1:numel(fac)
            p = p0; p.(props{a}) = p0.(props{a}) * fac(b);
            [g, sl] = screen_one(C, p, w, crit);
            if ~isequal(g, g0) || ~isequal(sort(sl), sort(s0))
                hit(end+1) = b; %#ok<AGROW>
            end
        end
        if isempty(hit), continue; end
        % report the change that occurs nearest to the original value, on
        % each side of it
        for side = [-1 1]
            hs = hit(sign(fac(hit) - 1) == side);
            if isempty(hs), continue; end
            [~, i] = min(abs(fac(hs) - 1)); b = hs(i);
            p = p0; p.(props{a}) = p0.(props{a}) * fac(b);
            [g, sl] = screen_one(C, p, w, crit);
            one(end+1) = struct('prop', props{a}, 'value', p.(props{a}), ...
                'factorNearest', fac(b), ...
                'enter', {char_join(C, find(g & ~g0)')}, ...
                'leave', {char_join(C, find(~g & g0)')}, ...
                'shortlist', {char_join(C, sl)}); %#ok<AGROW>
            fprintf('%-6s x%.3f (value %.4g): enter {%s}, leave {%s}, shortlist {%s}\n', ...
                props{a}, fac(b), p.(props{a}), strjoin(one(end).enter, '; '), ...
                strjoin(one(end).leave, '; '), strjoin(one(end).shortlist, '; '));
        end
    end
    if isempty(one), fprintf('no change for any single property\n'); end
    nP = numel(props); nC = 2^nP;
    Gs = false(nC, numel(g0)); sameS = false(nC, 1);
    for c = 0:nC-1
        p = p0;
        for a = 1:nP
            if bitget(c, a), f1 = 1.1; else, f1 = 0.9; end
            p.(props{a}) = p0.(props{a}) * f1;
        end
        [g, sl] = screen_one(C, p, w, crit);
        Gs(c+1, :) = g(:)';
        sameS(c+1) = isequal(sort(sl), sort(s0));
    end
    nSets = size(unique(Gs, 'rows'), 1);
    nBaseG = sum(all(Gs == repmat(g0(:)', nC, 1), 2));
    fprintf('all properties together: %d combinations, %d distinct sets of passing methods, original set in %d, original shortlist in %d\n', ...
            nC, nSets, nBaseG, sum(sameS));
    OUT.sens(end+1) = struct('name', R(r).name, 'one', one, 'nCorners', nC, ...
        'nGateSets', nSets, 'nBaseGateSet', nBaseG, 'nBaseShortlist', sum(sameS));
end

save(fullfile(here, 'results', 'res_screening.mat'), '-v7', 'OUT');
fprintf('\nSaved: results/res_screening.mat\n');
end

% ==========================================================================
function [gate, short] = screen_one(C, p, w, crit)
% criteria, score and shortlist for one property set, as in the main loop
nm = numel(C.methods); nc = numel(crit);
gate = false(nm, 1); M = zeros(nm, nc);
for i = 1:nm
    mth = C.methods(i);
    gate(i) = eval_gates(mth, p);
    for j = 1:nc
        M(i, j) = trap(mth.memb.(crit{j}), p.(crit{j}));
    end
end
S = double(gate) .* (M * w);
[~, order] = sort(S, 'descend');
short = order(ismember(order, find(gate)));
short = short(1:min(3, numel(short)));
short = short(:)';
end

function s = vec(name, p)
s = struct('name', name, 'p', p);
end

function tf = eval_gates(mth, p)
tf = true;
f = fieldnames(mth.gates);
for a = 1:numel(f)
    b = mth.gates.(f{a});
    x = p.(f{a});
    if isfinite(b(1)) && x < b(1), tf = false; return; end
    if isfinite(b(2)) && x > b(2), tf = false; return; end
end
for a = 1:numel(mth.require)
    if ~p.(mth.require{a}), tf = false; return; end
end
for a = 1:numel(mth.exclude)
    if p.(mth.exclude{a}), tf = false; return; end
end
end

function y = trap(t, x)
% trapezoid [x0 x1 x2 x3]; NaN on the right pair means open ended above,
% NaN on the left pair open ended below
x0 = t(1); x1 = t(2); x2 = t(3); x3 = t(4);
if isnan(x2) || isnan(x3)
    if x >= x1, y = 1;
    elseif x <= x0, y = 0;
    else, y = (x - x0) / (x1 - x0);
    end
    return
end
if isnan(x0) || isnan(x1)
    if x <= x2, y = 1;
    elseif x >= x3, y = 0;
    else, y = (x3 - x) / (x3 - x2);
    end
    return
end
if x <= x0 || x >= x3
    y = 0;
elseif x >= x1 && x <= x2
    y = 1;
elseif x < x1
    y = (x - x0) / max(x1 - x0, eps);
else
    y = (x3 - x) / max(x3 - x2, eps);
end
end

function rho = spearman(a, b)
ra = tiedrank_local(a); rb = tiedrank_local(b);
d = ra - rb; n = numel(a);
if n < 2, rho = NaN; return; end
rho = 1 - 6 * sum(d.^2) / (n * (n^2 - 1));
end

function r = tiedrank_local(x)
[~, i] = sort(x); r = zeros(size(x)); r(i) = 1:numel(x);
u = unique(x);
for k = 1:numel(u)
    m = (x == u(k));
    if sum(m) > 1, r(m) = mean(r(m)); end
end
end

function s = tern(c, a, b)
if c, s = a; else, s = b; end
end

function names = char_join(C, idx)
names = cell(1, numel(idx));
for i = 1:numel(idx), names{i} = C.methods(idx(i)).name; end
end
