function [J, Np, info] = coarse_eval(u, ctx, tag)
%COARSE_EVAL  One simulator call, the currency of the budget experiment.
%
%   [J, Np] = coarse_eval(u, ctx, tag) simulates the polymer design u and
%   returns the discounted value under the declared deck and the produced
%   oil. Every call is appended to the ledger with its design, its
%   objective, its wall time and the tag of the route that made it, so the
%   budget accounting of Section 8.3 is an audit trail rather than a
%   promise. The evaluator is deterministic.
%
%   TIME RESOLUTION AND THE DESIGN BOX. The schedule is uniform, and a
%   control switch therefore lands on a step boundary only to within one
%   step. A design adapted schedule was tried, with boundaries placed
%   exactly at the switches, and abandoned: it produced degenerate segments
%   the solver could not carry. The honest fix is a restriction rather than
%   a silent approximation, so the smallest slug in the design box lasts
%   several steps and every design the search can propose is resolved by
%   the evaluator that judges it.

if nargin < 3, tag = 'unknown'; end
t0 = tic;

slugPV = u(1); cfrac = u(2); startPV = u(3);
cinj = ctx.P.c_inj * cfrac;
T = ctx.T;
tStart = min(startPV * ctx.PV / ctx.Qtot, T);
tEnd   = min(tStart + slugPV * ctx.PV / ctx.Qtot, T);

cum = cumsum(ctx.dts);
ctrl = ones(numel(ctx.dts), 1);
ctrl(cum > tStart & cum <= tEnd) = 2;
dts = ctx.dts;

Ww = ctx.W0; for i = 1:numel(Ww), Ww(i).cp = 0; end
Wp = Ww; for i = ctx.inj(:)', Wp(i).cp = cinj; end

sched = struct();
sched.control(1) = struct('W', Ww);
sched.control(2) = struct('W', Wp);
sched.step.val = dts;
sched.step.control = ctrl;

ws = simulateScheduleAD(ctx.state0, ctx.model, sched, ...
                        'NonLinearSolver', ctx.nls);

n = numel(ws);
qo = zeros(n,1); qw = zeros(n,1); qwi = zeros(n,1);
for k = 1:n
    qo(k)  = -sum([ws{k}(ctx.isProd).qOs]);
    qw(k)  = -sum([ws{k}(ctx.isProd).qWs]);
    qwi(k) =  sum([ws{k}(~ctx.isProd).qWs]);
end
dt = dts(1:n);
Np = sum(qo .* dt);
mPoly = cinj * qwi .* (ctrl(1:n) == 2);
J = npv_from_rates(cumsum(dt), qo, qwi, qw, mPoly, ctx.E);

% The rate trajectories are stored, not just the scalars they produced. A
% value under a different price deck is a function of the trajectory, so a
% package that stores only J makes every re scoring a re simulation; the
% amortization account of Section 8.3 measures exactly that cost, and this
% field is what lets a later question be answered without paying it again.
% Added 14 August 2026; calls stored before that date carry only the scalars.
info = struct('u', u(:)', 'J', J, 'Np', Np, 'poly_kg', sum(mPoly .* dt), ...
              'secs', toc(t0), 'tag', tag, 'nsteps', n, ...
              'dt', dt(:)', 'qo', qo(:)', 'qw', qw(:)', 'qwi', qwi(:)', ...
              'mPoly', mPoly(:)');

if exist(ctx.ledger, 'file')
    S = load(ctx.ledger); LED = S.LED;
    % a ledger written before the trajectory fields existed has a narrower
    % struct, and MATLAB refuses the append unless the field sets match;
    % the old rows keep empty trajectories, which is exactly what they are
    miss = setdiff(fieldnames(info), fieldnames(LED));
    for mi = 1:numel(miss), [LED.(miss{mi})] = deal([]); end
    LED(end+1) = orderfields(info, LED);
else
    LED = info;
end
save(ctx.ledger, '-v7', 'LED');
fprintf('  [%-9s] slug %.3f c %.3f start %.3f -> J %.4f MUSD, Np %.5g  (%d steps, %.0f s)\n', ...
        tag, u(1), u(2), u(3), J/1e6, Np, n, info.secs);
end
