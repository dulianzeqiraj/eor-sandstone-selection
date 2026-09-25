function budget_plan(phase)
%BUDGET_PLAN  The planner half of the parallel budget data collection.
%
%   The evaluations are independent, so they run in parallel workers while
%   this function decides what to evaluate next. Two collections:
%
%     the Latin hypercube training library, entirely parallel by nature;
%
%     the direct route, a generalized pattern search with COMPLETE POLLING,
%     the parallel variant of the compass search named in Section 7: all
%     six poll points of the three dimensional box are evaluated together,
%     the poll accepts the best improvement, and the step halves when a
%     poll fails. The call count is identical to the sequential variant, so
%     the budget accounting is unchanged and only the wall clock moves.
%
%   Calls already made by the sequential attempt are reused from the
%   preserved ledger rather than repeated.
%
%   budget_plan('init')   plan the first round
%   budget_plan('step')   collect the last round, plan the next, or finish
%   budget_plan('finish') write res_lhs.mat and res_direct.mat

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
jobs = fullfile(here, 'jobs');
if ~exist(jobs, 'dir'), mkdir(jobs); end
sf = fullfile(jobs, 'state.mat');

N_LHS = 10;
B_MAX = 12;

switch phase
case 'init'
    ctx = coarse_ctx();
    rng(42);
    Xn = lhsdesign_local(N_LHS, 3);
    X = ctx.lb + Xn .* (ctx.ub - ctx.lb);
    Y = nan(N_LHS, 1);

    % reuse whatever the sequential attempt already paid for
    pf = fullfile(here, 'results', 'ledger_phase1.mat');
    nReuse = 0;
    if exist(pf, 'file')
        S = load(pf); LED = S.LED;
        for k = 1:numel(LED)
            d = vecnorm(X - LED(k).u, 2, 2);
            [dm, im] = min(d);
            if dm < 1e-9 && isnan(Y(im))
                Y(im) = LED(k).J; nReuse = nReuse + 1;
            end
        end
    end
    fprintf('LHS: %d designs, %d reused from the stopped run\n', N_LHS, nReuse);

    st = struct('stage', 'lhs', 'round', 1, 'X', X, 'Y', Y, ...
                'lb', ctx.lb, 'ub', ctx.ub, 'nCall', 0, ...
                'trace_u', [], 'trace_J', [], 'x', [], 'Jx', [], ...
                'step', [], 'best_u', [], 'best_J', -inf);
    todo = find(isnan(Y));
    emit(jobs, 1, X(todo,:), 'lhs', numel(todo));
    st.pending = todo;
    save(sf, '-v7', 'st');

case 'step'
    L = load(sf); st = L.st;
    r = st.round;
    [Jr, ok] = collect(jobs, r, numel(st.pending));
    assert(ok, 'budget_plan: round %d outputs incomplete', r);

    switch st.stage
    case 'lhs'
        st.Y(st.pending) = Jr;
        fprintf('LHS complete: best %.4f MUSD\n', max(st.Y)/1e6);
        % start the direct route at the box centre
        st.stage = 'poll_seed';
        st.x = (st.lb + st.ub) / 2;
        st.step = (st.ub - st.lb) / 4;
        st.round = r + 1;
        emit(jobs, st.round, st.x, 'direct', 1);
        st.pending = 1;

    case 'poll_seed'
        st.Jx = Jr(1);
        st.nCall = st.nCall + 1;
        st.trace_u = st.x; st.trace_J = st.Jx;
        st.best_u = st.x; st.best_J = st.Jx;
        st = pollRound(st, jobs, r + 1);

    case 'poll'
        P = st.poll;
        st.nCall = st.nCall + numel(Jr);
        st.trace_u = [st.trace_u; P];
        st.trace_J = [st.trace_J; Jr(:)];
        [Jb, ib] = max(Jr);
        if Jb > st.Jx
            st.x = P(ib,:); st.Jx = Jb;
            if Jb > st.best_J, st.best_J = Jb; st.best_u = P(ib,:); end
        else
            st.step = st.step / 2;
        end
        fprintf('poll done: %d calls used, incumbent %.4f MUSD, step %s\n', ...
                st.nCall, st.Jx/1e6, mat2str(st.step, 3));
        if st.nCall >= B_MAX || all(st.step < (st.ub - st.lb)/64)
            st.stage = 'done';
            save(sf, '-v7', 'st');
            fid = fopen(fullfile(jobs, 'DONE'), 'w'); fclose(fid);
            fprintf('direct route finished at %d calls\n', st.nCall);
            return
        end
        st = pollRound(st, jobs, r + 1);
    end
    save(sf, '-v7', 'st');

case 'finish'
    L = load(sf); st = L.st;
    X = st.X; Y = st.Y; %#ok<NASGU>
    save(fullfile(here, 'results', 'res_lhs.mat'), '-v7', 'X', 'Y');
    trace = struct('u', {}, 'J', {}, 'best', {});
    b = -inf;
    for k = 1:numel(st.trace_J)
        b = max(b, st.trace_J(k));
        trace(end+1) = struct('u', st.trace_u(k,:), 'J', st.trace_J(k), 'best', b); %#ok<AGROW>
    end
    best = struct('u', st.best_u, 'J', st.best_J);
    save(fullfile(here, 'results', 'res_direct.mat'), '-v7', 'trace', 'best');
    fprintf('\nwritten: res_lhs.mat (%d designs), res_direct.mat (%d calls)\n', ...
            numel(Y), numel(trace));
    fprintf('direct best %.4f MUSD at slug %.3f c %.3f start %.3f\n', ...
            best.J/1e6, best.u);
end
end

% ==========================================================================
function st = pollRound(st, jobs, r)
% the complete poll: both signs in each coordinate, clipped to the box
P = [];
for d = 1:3
    for sgn = [1, -1]
        xt = st.x; xt(d) = xt(d) + sgn * st.step(d);
        xt = min(max(xt, st.lb), st.ub);
        if any(abs(xt - st.x) > 1e-12), P = [P; xt]; end %#ok<AGROW>
    end
end
P = unique(P, 'rows', 'stable');
st.stage = 'poll'; st.poll = P; st.round = r; st.pending = 1:size(P,1);
emit(jobs, r, P, 'direct', size(P,1));
end

function emit(jobs, r, U, tag, nw)
nw = max(1, min(nw, 7));
save(fullfile(jobs, sprintf('r%d_in.mat', r)), '-v7', 'U', 'tag');
fid = fopen(fullfile(jobs, 'NEXT'), 'w');
fprintf(fid, '%d %d', r, nw);
fclose(fid);
fprintf('round %d: %d designs on %d workers\n', r, size(U,1), nw);
end

function [J, ok] = collect(jobs, r, n)
J = nan(n, 1); ok = true;
d = dir(fullfile(jobs, sprintf('r%d_out*.mat', r)));
for i = 1:numel(d)
    S = load(fullfile(d(i).folder, d(i).name));
    J(S.idx) = S.J(S.idx);
end
if any(isnan(J)), ok = false; end
end

function X = lhsdesign_local(n, d)
X = zeros(n, d);
for j = 1:d
    p = randperm(n)';
    X(:, j) = (p - 1 + rand(n, 1)) / n;
end
end
