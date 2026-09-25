function run_parallel(stage)
%RUN_PARALLEL  The parallel drivers of the pipeline, in MATLAB.
%
%   run_parallel('budget')    the budget experiment's data collection
%   run_parallel('analyze')   the verification round of budget_analyze
%   run_parallel('validate')  the evaluator validation round
%
%   These replace the three shell drivers the study was run with, so that the
%   released package is MATLAB throughout and a reader on any platform needs
%   nothing but MATLAB to repeat the runs. The behaviour is the one the shells
%   had, because it is the behaviour the stored results came out of: a planner
%   decides what to evaluate, several MATLAB processes evaluate it together,
%   and the planner is called again when they are done.
%
%   The separate processes matter and are not an optimization. Section 9.4 of
%   the paper measures how far a value moves between execution configurations,
%   and the figure it reports for the parallel stage came from workers launched
%   exactly this way. Collapsing them into one process would change the numbers
%   by about a tenth of a per cent and quietly invalidate that measurement.
%
%   A round is finished when every worker's output file exists, which is the
%   signal the workers themselves write. Nothing here polls a process list.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));
jobs = fullfile(here, 'jobs');
if ~exist(jobs, 'dir'), mkdir(jobs); end

switch lower(stage)
    case 'budget'
        delete_if(fullfile(jobs, 'DONE'));
        delete_if(fullfile(jobs, 'NEXT'));
        fprintf('=== planner: init ===\n');
        budget_plan('init');
        while ~exist(fullfile(jobs, 'DONE'), 'file')
            if ~exist(fullfile(jobs, 'NEXT'), 'file')
                fprintf('planner emitted no round; stopping\n');
                break
            end
            [R, NW] = read_next(jobs);
            for f = dir(fullfile(jobs, sprintf('r%d_out*.mat', R)))'
                delete(fullfile(jobs, f.name));
            end
            fprintf('=== round %d on %d workers, %s ===\n', R, NW, clock_str());
            run_round(fullfile(jobs, sprintf('r%d_in.mat', R)), NW, jobs);
            fprintf('--- round %d evaluated, %s ---\n', R, clock_str());
            budget_plan('step');
        end
        fprintf('=== planner: finish ===\n');
        budget_plan('finish');
        fprintf('=== data collection complete, %s ===\n', clock_str());

    case 'analyze'
        delete_if(fullfile(jobs, 'DONE'));
        for f = dir(fullfile(jobs, 'a1_out*.mat'))'
            delete(fullfile(jobs, f.name));
        end
        budget_analyze('emit');
        [~, NW] = read_next(jobs);
        fprintf('=== verifikimet: %d punetore, %s ===\n', NW, clock_str());
        run_round(fullfile(jobs, 'a1_in.mat'), NW, jobs);
        fprintf('=== verifikuar, %s ===\n', clock_str());

    case 'validate'
        validate_evaluator('emit');
        [~, NW] = read_next(jobs);
        for f = dir(fullfile(jobs, 'v0_out*.mat'))'
            delete(fullfile(jobs, f.name));
        end
        fprintf('=== %d workers, %s ===\n', NW, clock_str());
        run_round(fullfile(jobs, 'v0_in.mat'), NW, jobs);
        fprintf('=== evaluated, %s ===\n', clock_str());
        validate_evaluator('report');

    otherwise
        error('run_parallel: stage must be budget, analyze or validate, not %s', stage);
end
end

% ==========================================================================
function run_round(inFile, nw, jobs)
%RUN_ROUND  Launch nw workers on one input file and wait for all of them.
exe = fullfile(matlabroot, 'bin', 'matlab');
outs = cell(1, nw);
for w = 1:nw
    outs{w} = strrep(inFile, '_in.mat', sprintf('_out%d.mat', w));
    delete_if(outs{w});
    logf = fullfile(jobs, sprintf('w%d.log', w));
    call = sprintf('eval_batch(''%s'', %d, %d)', esc(inFile), w, nw);
    if ispc
        cmd = sprintf('start "" /b "%s" -batch "%s" > "%s" 2>&1', exe, call, logf);
    else
        cmd = sprintf('"%s" -batch "%s" > "%s" 2>&1 &', exe, call, logf);
    end
    [st, msg] = system(cmd);
    if st ~= 0
        error('run_parallel: worker %d would not start: %s', w, strtrim(msg));
    end
end
wait_for(outs, jobs);
end

% --------------------------------------------------------------------------
function wait_for(outs, jobs)
%WAIT_FOR  Block until every worker has written its output file.
%
%   A worker that dies leaves no output and no error here, so the wait also
%   watches the clock and says which worker went quiet and where its log is.
t0 = tic;
limit = 12 * 3600;
done = false(1, numel(outs));
while ~all(done)
    for w = 1:numel(outs)
        if ~done(w) && exist(outs{w}, 'file')
            done(w) = true;
            fprintf('    worker %d done (%d of %d)\n', w, sum(done), numel(outs));
        end
    end
    if all(done), break, end
    if toc(t0) > limit
        missing = find(~done);
        error(['run_parallel: worker %d has not written its output after %.1f h. ' ...
               'Its log is %s.'], missing(1), toc(t0)/3600, ...
              fullfile(jobs, sprintf('w%d.log', missing(1))));
    end
    pause(5);
end
end

% --------------------------------------------------------------------------
function [R, NW] = read_next(jobs)
%READ_NEXT  The round and worker count the planner asked for.
p = fullfile(jobs, 'NEXT');
assert(exist(p, 'file') == 2, 'run_parallel: the planner wrote no %s', p);
fid = fopen(p, 'r');
v = fscanf(fid, '%d %d');
fclose(fid);
delete(p);
assert(numel(v) >= 2, 'run_parallel: %s does not hold a round and a worker count', p);
R = v(1); NW = v(2);
end

% --------------------------------------------------------------------------
function delete_if(p)
if exist(p, 'file'), delete(p); end
end

function s = esc(p)
s = strrep(p, '''', '''''');
end

function s = clock_str()
s = datestr(now, 'HH:MM:SS'); %#ok<TNOW1,DATST>
end
