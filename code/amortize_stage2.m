function amortize_stage2()
%AMORTIZE_STAGE2  The amortization account, re scored from stored trajectories.
%
%   Stage 1 counted the simulator calls each route needs for each re asked
%   question of amortization_design.md. This stage supplies the values, for
%   every route that can be answered without buying a new search: the
%   library, rebuilt with trajectories by run_amortize_lib, and the proxy
%   route's nominees, evaluated with trajectories by run_amortize_nominees.
%   Both are re scored here under every question's deck at no simulator
%   cost, which is the whole point the account exists to demonstrate.
%
%   The direct route is absent by decision, not by oversight: its answer to
%   a moved deck is a new search of thirteen calls, and this study did not
%   buy it. The manuscript says so.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

E0 = economics_deck();
bbl = 0.158987;
LB = load(fullfile(here, 'results', 'res_amortize_lib.mat')); LB = LB.R;
NM = load(fullfile(here, 'results', 'res_amortize_nom.mat')); NM = NM.R;

Q = struct('name', {}, 'E', {}, 'ubSlug', {});
Q(1) = struct('name', 'Q1 declared deck', 'E', E0, 'ubSlug', 2.4);
Q(2) = struct('name', 'Q2 oil 50 USD/bbl', ...
              'E', setfield(E0, 'oil_usd_m3', 50/bbl), 'ubSlug', 2.4);   %#ok<SFLD>
Q(3) = struct('name', 'Q3 water 3.00 USD/bbl', ...
              'E', setfield(E0, 'wprod_usd_m3', 3.00/bbl), 'ubSlug', 2.4); %#ok<SFLD>
Q(4) = struct('name', 'Q4 slug bound 1.2 PV', 'E', E0, 'ubSlug', 1.2);

fprintf('=== AMORTIZATION, STAGE 2: values re scored from stored trajectories ===\n');
fprintf('library %d designs, proxy nominees %d designs, all with trajectories\n\n', ...
        numel(LB.J), numel(NM.J));

A = struct();
for q = 1:numel(Q)
    Eq = Q(q).E; ubs = Q(q).ubSlug;

    % library: re score every stored design, then keep those inside the box
    JL = arrayfun(@(i) rescore(LB.traj{i}, Eq), 1:numel(LB.J))';
    inBox = LB.X(:,1) <= ubs + 1e-12;
    [bestL, bi] = max(JL(inBox));
    Xin = LB.X(inBox, :);

    % proxy: re score its nominees, keep those inside the box
    JN = arrayfun(@(i) rescore(NM.traj{i}, Eq), 1:numel(NM.J))';
    inBoxN = NM.U(:,1) <= ubs + 1e-12;
    [bestN, ni] = max(JN(inBoxN));
    Un = NM.U(inBoxN, :);

    fprintf('--- %s ---\n', Q(q).name);
    fprintf('library best %9.4f MUSD at slug %.4f  (%d of %d designs in box)\n', ...
            bestL/1e6, Xin(bi,1), sum(inBox), numel(JL));
    fprintf('proxy   best %9.4f MUSD at slug %.4f  (%d of %d nominees in box)\n', ...
            bestN/1e6, Un(ni,1), sum(inBoxN), numel(JN));
    fprintf('proxy minus library: %+8.4f MUSD\n\n', (bestN - bestL)/1e6);

    A(q).name = Q(q).name;
    A(q).libBest = bestL; A(q).libArg = Xin(bi,:);
    A(q).proxyBest = bestN; A(q).proxyArg = Un(ni,:);
    A(q).gap = bestN - bestL;
    % the declared change itself, so the manuscript's statement of each
    % question is gated by the same harness as its result
    A(q).oil_usd_bbl = Eq.oil_usd_m3 * bbl;
    A(q).wprod_usd_bbl = Eq.wprod_usd_m3 * bbl;
    A(q).ubSlug = ubs;
end

save(fullfile(here, 'results', 'res_amortize.mat'), '-v7', 'A');
fprintf('Saved: results/res_amortize.mat\n');
end

% ==========================================================================
function J = rescore(tr, E)
%RESCORE  The value of a stored trajectory under any price deck, no simulator.
J = npv_from_rates(cumsum(tr.dt(:)), tr.qo(:), tr.qwi(:), tr.qw(:), tr.mPoly(:), E);
end
