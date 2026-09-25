function run_amortize_q4()
%RUN_AMORTIZE_Q4  The proxy route's three nominees under the narrowed box.
%
%   Q4 of amortization_design.md halves the slug bound, so the proxy route
%   re ranks inside the smaller box and nominates three designs none of
%   which the study had evaluated. Section 8.3 counts only verified answers,
%   so these are the three calls the account says that question costs, and
%   this driver pays them.
%
%   SERIAL, and that is the point. The determinism probe measured the
%   evaluator as exact within an execution configuration and different by up
%   to one percent across configurations, and the original library and
%   direct search were serial. These calls therefore run serially too, so
%   the Q4 numbers can be compared with the stored library without carrying
%   a configuration difference into the comparison. Three calls, about an
%   hour serial, which is the price of a comparison that means something.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

N = load(fullfile(here, 'results', 'amort_nominees_q4.mat'));
U = N.U4;
n = size(U, 1);
fprintf('=== AMORTIZATION Q4 NOMINEES: %d designs, serial, trajectories stored ===\n', n);
p = gcp('nocreate');
assert(isempty(p), 'run_amortize_q4: a pool is open, these calls must be serial');

ctx = coarse_ctx();
J = zeros(n, 1);
traj = cell(n, 1);
for i = 1:n
    [J(i), ~, info] = coarse_eval(U(i,:), ctx, sprintf('amort-q4n%d', i));
    traj{i} = struct('dt', info.dt, 'qo', info.qo, 'qw', info.qw, ...
                     'qwi', info.qwi, 'mPoly', info.mPoly);
end

R = struct();
R.U = U; R.J = J; R.traj = traj; R.serial = true;
save(fullfile(here, 'results', 'res_amortize_q4.mat'), '-v7', 'R');
fprintf('\nSaved: results/res_amortize_q4.mat\n');
for i = 1:n
    fprintf('  slug %.4f c %.4f -> J %.4f MUSD\n', U(i,1), U(i,2), J(i)/1e6);
end
end
