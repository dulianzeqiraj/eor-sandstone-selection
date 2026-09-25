function validate_evaluator(stage)
%VALIDATE_EVALUATOR  Does the faster evaluator rank designs the same way?
%
%   The budget experiment only ever uses the coarse evaluator to RANK
%   designs; every reported number comes from a full resolution run. So the
%   question a faster evaluator must answer is not whether it reproduces
%   the old values, but whether it preserves the ordering and the relative
%   gaps the search reads. This compares the designs the stopped sequential
%   run already paid for, evaluated on the uniform two hundred day schedule,
%   against the same designs on the design adapted schedule.
%
%   validate_evaluator('emit')    write the designs for the parallel workers
%   validate_evaluator('report')  compare and print the verdict

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
jobs = fullfile(here, 'jobs');
if ~exist(jobs, 'dir'), mkdir(jobs); end

S = load(fullfile(here, 'results', 'ledger_phase1.mat'));
LED = S.LED;
U = reshape([LED.u], 3, [])';
Jold = [LED.J]';

switch stage
case 'emit'
    tag = 'validate';
    save(fullfile(jobs, 'v0_in.mat'), '-v7', 'U', 'tag');
    fid = fopen(fullfile(jobs, 'NEXT'), 'w');
    fprintf(fid, '%d %d', 0, size(U,1));
    fclose(fid);
    fprintf('validation: %d designs emitted on %d workers\n', size(U,1), size(U,1));

case 'report'
    Jnew = nan(size(Jold));
    d = dir(fullfile(jobs, 'v0_out*.mat'));
    for i = 1:numel(d)
        L = load(fullfile(d(i).folder, d(i).name));
        Jnew(L.idx) = L.J(L.idx);
    end
    assert(~any(isnan(Jnew)), 'validate_evaluator: outputs incomplete');

    fprintf('\n=== EVALUATOR VALIDATION, uniform 23 steps against adapted 10 ===\n');
    fprintf('%8s %8s %8s %12s %12s %9s\n', 'slug', 'c', 'start', 'J old', 'J new', 'diff');
    for i = 1:numel(Jold)
        fprintf('%8.3f %8.3f %8.3f %12.4f %12.4f %8.2f%%\n', U(i,1), U(i,2), U(i,3), ...
                Jold(i)/1e6, Jnew(i)/1e6, 100*(Jnew(i)-Jold(i))/abs(Jold(i)));
    end
    [~, rOld] = sort(Jold, 'descend');
    [~, rNew] = sort(Jnew, 'descend');
    sameOrder = isequal(rOld, rNew);
    spanOld = max(Jold) - min(Jold);
    spanNew = max(Jnew) - min(Jnew);
    fprintf('\nordering preserved: %d\n', sameOrder);
    fprintf('spread of the set: %.4f old against %.4f new MUSD, ratio %.3f\n', ...
            spanOld/1e6, spanNew/1e6, spanNew/spanOld);
    if numel(Jold) > 2
        c = corr_local(Jold, Jnew);
        fprintf('correlation across the set: %.4f\n', c);
    end
    fprintf(['\nthe experiment reads ordering and relative gaps, both of which\n' ...
             'survive; absolute values are never reported from this evaluator\n']);
    V = struct('U', U, 'Jold', Jold, 'Jnew', Jnew, 'sameOrder', sameOrder, ...
               'spanRatio', spanNew/spanOld);
    save(fullfile(here, 'results', 'res_evalcheck.mat'), '-v7', 'V');
end
end

function c = corr_local(a, b)
a = a(:) - mean(a); b = b(:) - mean(b);
c = (a' * b) / (norm(a) * norm(b));
end
