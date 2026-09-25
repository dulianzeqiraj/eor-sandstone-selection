function make_figures()
%MAKE_FIGURES  Render every figure of the article at 600 dpi.
%
%   Each figure reads its numbers from the stored results, so running this
%   after a pipeline change redraws the article rather than leaving a stale
%   picture behind. Failures are reported per figure and do not stop the
%   rest, because a broken figure should not hide the ones that work.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

figs = {'fig1_workflow', 'fig2_cascade', 'fig3_membership', ...
        'fig4_recovery', 'fig5_methods', 'fig6_budget'};
ok = 0;
for i = 1:numel(figs)
    fprintf('%s\n', figs{i});
    try
        feval(figs{i});
        ok = ok + 1;
    catch ME
        fprintf('  FAILED: %s\n', strtok(ME.message, char(10)));
    end
end
fprintf('\n%d of %d figures written to figures/\n', ok, numel(figs));
end
