function eval_batch(inFile, wid, nw)
%EVAL_BATCH  One worker of the parallel evaluator.
%
%   eval_batch(inFile, wid, nw) evaluates the designs of inFile whose index
%   satisfies mod(i-1, nw) == wid-1 and writes them to the matching output
%   file. Splitting the identical evaluator across processes changes the
%   wall clock and nothing else: the same designs are simulated with the
%   same solver settings and the same schedule, so every value is what the
%   sequential run would have produced.
%
%   Each worker is held to a share of the machine's threads, because four
%   processes at two threads beat one process at eight on this problem.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
maxNumCompThreads(max(1, floor(feature('numcores') / nw)));

S = load(inFile);
U = S.U;
tag = S.tag;
ctx = coarse_ctx();
ctx.ledger = fullfile(here, 'results', sprintf('ledger_w%d.mat', wid));
if exist(ctx.ledger, 'file'), delete(ctx.ledger); end

idx = find(mod((1:size(U,1))' - 1, nw) == wid - 1);
J = nan(size(U,1), 1);
Np = nan(size(U,1), 1);
for a = 1:numel(idx)
    i = idx(a);
    fprintf('[w%d] design %d of %d\n', wid, i, size(U,1));
    [J(i), Np(i)] = coarse_eval(U(i,:), ctx, tag);
end
outFile = strrep(inFile, '_in.mat', sprintf('_out%d.mat', wid));
save(outFile, '-v7', 'J', 'Np', 'idx');
fprintf('[w%d] wrote %s\n', wid, outFile);
end
