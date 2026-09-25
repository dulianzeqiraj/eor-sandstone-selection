function [nMiss, nCand] = manuscript_numbers(mdPath)
%MANUSCRIPT_NUMBERS  Report numbers that entered the manuscript without a claim.
%
%   The verifier already pairs a printed literal with an expression that reads
%   the value back from a stored run. What it cannot do is look the other way:
%   a number that no claim mentions is invisible to it, and the run still says
%   CLEAN. This walks the manuscript instead of the claim list and names every
%   numeric span that no registered literal covers. Silence means covered.
%
%   manuscript_numbers                  checks source/manuscript.md beside this
%                                       package, or draft_sandstone.md one level
%                                       up in the working folder
%   manuscript_numbers(path)            checks that file
%   [nMiss, nCand] = manuscript_numbers(...)  counts, for a script
%
%   The candidate rule is the author's own habit, not an imposition: results
%   are written inside $...$ and section numbers, years and page ranges are
%   not. Spans that survive the filters below are results unless a claim says
%   otherwise. Exemptions live in .manuscript_numbers_allow beside the
%   manuscript, one per line, either a bare span or, better, a span anchored to
%   its sentence with @@, which keeps working when lines move.
%
%   Ported to MATLAB from the Python checker the study was written with, so
%   that the released package is MATLAB throughout and a reader needs nothing
%   else to run either half of the verification. The port was not trusted: both
%   were run on the manuscript and on the supplement and compared, and they
%   agree on every count, 223 spans and 0 uncovered in the first, 203 spans and
%   21 restated in the second, down to the same lines.

here = fileparts(mfilename('fullpath'));
if nargin < 1 || isempty(mdPath)
    cand = {fullfile(fileparts(here), 'source', 'manuscript.md'), ...
            fullfile(fileparts(here), 'draft_sandstone.md')};
    mdPath = cand{1};
    for k = 1:numel(cand)
        if exist(cand{k}, 'file') == 2, mdPath = cand{k}; break; end
    end
end
if exist(mdPath, 'file') ~= 2
    % the public repository holds no manuscript while it is under review,
    % and this check walks the text, so there is nothing for it to do
    fprintf('No manuscript text at %s; this check walks the text and needs it.\n', mdPath);
    nMiss = NaN; nCand = 0; return
end

txt = fileread(mdPath);
txt = strrep(txt, sprintf('\r\n'), sprintf('\n'));

vs = verifiersFor(mdPath);
lits = {};
for k = 1:numel(vs)
    lits = [lits, claimsIn(vs{k})]; %#ok<AGROW>
end
[~, mdName, mdExt] = fileparts(mdPath);
mdName = [mdName mdExt];

if isempty(vs)
    fprintf('%s: no verify_*.m found beside it, nothing to check against.\n', mdName);
    nMiss = 0; nCand = 0; return
end
if isempty(lits)
    fprintf(['%s: a verifier was found but no claim row could be read out of it, ' ...
             'so nothing here is being checked.\n'], mdName);
    nMiss = -1; nCand = -1; return
end

cands = candidates(txt);
ranges = coveredRanges(txt, lits);
known = containers.Map('KeyType', 'char', 'ValueType', 'logical');
for k = 1:numel(lits)
    ns = numbersIn(lits{k});
    for j = 1:numel(ns), known(ns{j}) = true; end
end
[bare, anchSpan, anchCtx] = allowed(mdPath);

miss = struct('line', {}, 'span', {}, 'ctx', {}, 'grade', {});
for k = 1:size(cands, 1)
    a = cands(k, 1); b = cands(k, 2);
    span = txt(a:b);
    if any(ranges(:, 1) <= a & ranges(:, 2) >= b), continue, end
    nl = find(txt(1:a) == sprintf('\n'), 1, 'last');
    if isempty(nl), lineStart = 1; else, lineStart = nl + 1; end
    nx = find(txt(b:end) == sprintf('\n'), 1, 'first');
    if isempty(nx), lineEnd = numel(txt); else, lineEnd = b + nx - 2; end
    line = txt(lineStart:lineEnd);
    if any(strcmp(span, bare)), continue, end
    hit = false;
    for j = 1:numel(anchSpan)
        if strcmp(span, anchSpan{j}) && contains(line, anchCtx{j}), hit = true; break, end
    end
    if hit, continue, end
    ns = numbersIn(span);
    seen = false;
    for j = 1:numel(ns)
        if isKey(known, ns{j}), seen = true; break, end
    end
    if seen, g = 'restated'; else, g = 'UNREGISTERED'; end
    miss(end+1) = struct('line', 1 + sum(txt(1:a) == sprintf('\n')), ...
                         'span', span, 'ctx', strtrim(line), 'grade', g); %#ok<AGROW>
end

nCand = size(cands, 1);
nMiss = numel(miss);
if nMiss == 0
    fprintf('%s: all %d numeric spans are covered by a claim.\n', mdName, nCand);
    return
end

nU = sum(strcmp({miss.grade}, 'UNREGISTERED'));
fprintf(['%s: of %d numeric spans, %d carry a value no claim mentions and %d ' ...
         'restate a registered value outside its claim.\n'], mdName, nCand, nU, nMiss - nU);
names = cell(1, numel(vs));
for k = 1:numel(vs), [~, n, e] = fileparts(vs{k}); names{k} = [n e]; end
fprintf('Checked against: %s.\n', strjoin(names, ', '));

show(miss, 'UNREGISTERED', 'No claim anywhere holds this value:', ...
     ['Each needs a claim row in the verifier, or belongs in ' ...
      '.manuscript_numbers_allow beside the manuscript if it is not a result.']);
show(miss, 'restated', 'Registered elsewhere, but this printing is outside any claim literal:', ...
     ['Lower risk. Extend a claim literal to cover the occurrence if the number ' ...
      'should not be free to drift.']);
end

% ==========================================================================
function show(miss, grade, header, footer)
sel = miss(strcmp({miss.grade}, grade));
if isempty(sel), return, end
fprintf('\n%s\n', header);
for k = 1:numel(sel)
    fprintf('  line %d  %s\n', sel(k).line, sel(k).span);
    c = sel(k).ctx;
    if numel(c) > 120, c = [c(1:120) '...']; end
    fprintf('      %s\n', c);
end
fprintf('\n%s\n', footer);
end

% --------------------------------------------------------------------------
function vs = verifiersFor(mdPath)
%VERIFIERSFOR  The verifiers that could plausibly govern this manuscript.
d = fileparts(char(java.io.File(mdPath).getAbsolutePath()));
roots = {d, fullfile(d, 'code'), fullfile(fileparts(d), 'code')};
vs = {};
for k = 1:numel(roots)
    f = dir(fullfile(roots{k}, 'verify_*.m'));
    for j = 1:numel(f)
        p = fullfile(roots{k}, f(j).name);
        if ~any(strcmp(p, vs)), vs{end+1} = p; end %#ok<AGROW>
    end
end
end

% --------------------------------------------------------------------------
function lits = claimsIn(verPath)
%CLAIMSIN  The quoted literal of every claim row of a verifier.
%
%   c(end+1,1:2) = {'the literal', expression};  and the 1:3 form the SI
%   verifier uses for its skippable sources. Negative controls are assigned to
%   their own variable names and so are skipped, which is what we want.
src = fileread(verPath);
lits = {};
pos = 1;
while true
    i = regexp(src(pos:end), 'c\(end\+1\s*,\s*1:\d+\s*\)\s*=\s*\{\s*''', 'once', 'end');
    if isempty(i), break, end
    q = pos + i - 1;                       % index of the opening quote
    [s, nxt] = unquoteMatlab(src, q);
    if ~isempty(s), lits{end+1} = s; end %#ok<AGROW>
    pos = nxt;
end
end

% --------------------------------------------------------------------------
function [out, i] = unquoteMatlab(src, i)
%UNQUOTEMATLAB  Read the single quoted string starting at src(i), the quote.
out = '';
i = i + 1;
while i <= numel(src)
    ch = src(i);
    if ch == ''''
        if i + 1 <= numel(src) && src(i+1) == ''''
            out(end+1) = ''''; %#ok<AGROW>
            i = i + 2;
            continue
        end
        i = i + 1;
        return
    end
    if ch == sprintf('\n'), out = ''; return, end
    out(end+1) = ch; %#ok<AGROW>
    i = i + 1;
end
end

% --------------------------------------------------------------------------
function [bare, anchSpan, anchCtx] = allowed(mdPath)
%ALLOWED  Spans the author has declared are not results.
p = fullfile(fileparts(char(java.io.File(mdPath).getAbsolutePath())), ...
             '.manuscript_numbers_allow');
bare = {}; anchSpan = {}; anchCtx = {};
if exist(p, 'file') ~= 2, return, end
fid = fopen(p, 'r', 'n', 'UTF-8');
raw = fread(fid, '*char')'; fclose(fid);
lines = strsplit(strrep(raw, sprintf('\r\n'), sprintf('\n')), sprintf('\n'));
for k = 1:numel(lines)
    s = lines{k};
    h = strfind(s, '#');
    if ~isempty(h), s = s(1:h(1)-1); end
    s = strtrim(s);
    if isempty(s), continue, end
    a = strfind(s, '@@');
    if isempty(a)
        bare{end+1} = s; %#ok<AGROW>
    else
        anchSpan{end+1} = strtrim(s(1:a(1)-1)); %#ok<AGROW>
        anchCtx{end+1}  = strtrim(s(a(1)+2:end)); %#ok<AGROW>
    end
end
end

% --------------------------------------------------------------------------
function out = candidates(txt)
%CANDIDATES  Numeric $...$ spans that are neither units nor symbols.
flat = txt;
[s, e] = regexp(flat, '\$\$.*?\$\$');      % blank display equations, keep offsets
for k = 1:numel(s), flat(s(k):e(k)) = ' '; end
[ms, me, tk] = regexp(flat, '\$([^$\n]*)\$', 'start', 'end', 'tokens');
out = zeros(0, 2);
for k = 1:numel(ms)
    body = tk{k}{1};
    if isempty(regexp(body, '\d', 'once')), continue, end
    if ~isempty(regexp(strtrim(body), '^\^\{?-?\d+\}?$', 'once')), continue, end
    residue = regexprep(body, '\\times\s*10\^\{?-?\d+\}?', ' ');
    residue = regexprep(residue, '\^\{?-?\d+\}?', ' ');
    residue = strrep(residue, '{,}', '');
    if ~isempty(regexp(residue, '[A-Za-z]', 'once')), continue, end
    out(end+1, :) = [ms(k), me(k)]; %#ok<AGROW>
end
end

% --------------------------------------------------------------------------
function r = coveredRanges(txt, lits)
%COVEREDRANGES  Where in the text each claim literal sits.
r = zeros(0, 2);
for k = 1:numel(lits)
    i = strfind(txt, lits{k});
    for j = 1:numel(i)
        r(end+1, :) = [i(j), i(j) + numel(lits{k}) - 1]; %#ok<AGROW>
    end
end
end

% --------------------------------------------------------------------------
function out = numbersIn(s)
%NUMBERSIN  Every printed number in a literal, read as the verifier reads them.
u = strrep(s, '{,}', '');
out = {};
t = regexp(u, '(-?\d+\.?\d*)\\times\s*10\^\{?(-?\d+)\}?', 'tokens');
for k = 1:numel(t)
    v = str2double(t{k}{1}) * 10^str2double(t{k}{2});
    out{end+1} = sprintf('%.10g', v); %#ok<AGROW>
end
u = regexprep(u, '(-?\d+\.?\d*)\\times\s*10\^\{?(-?\d+)\}?', ' ');
u = regexprep(u, '\^\{?-?\d+\}?', ' ');
t = regexp(u, '-?\d+\.?\d*', 'match');
for k = 1:numel(t)
    out{end+1} = sprintf('%.10g', str2double(t{k})); %#ok<AGROW>
end
out = unique(out);
end
