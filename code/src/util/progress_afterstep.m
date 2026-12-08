function fn = progress_afterstep(stage, nTotal, pctLo, pctHi)
%PROGRESS_AFTERSTEP  Per timestep progress callback for simulateScheduleAD.
%
%   fn = progress_afterstep(stage, nTotal, pctLo, pctHi) returns a function
%   for the 'afterStepFn' option: after each solved control step it maps the
%   step count onto the [pctLo, pctHi] band of the whole job and publishes
%   it through progress_write, so that progress.json follows the
%   simulation step by step.

    function [model, states, reports, solver, ok] = after(model, states, reports, solver, schedule, simtime) %#ok<INUSD>
        ok = true;
        done = sum(~cellfun(@isempty, reports));
        pct = pctLo + (pctHi - pctLo) * done / max(nTotal, 1);
        progress_write(stage, pct, sprintf('hapi %d nga %d', done, nTotal));
    end
fn = @after;
end
