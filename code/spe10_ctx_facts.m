function spe10_ctx_facts()
%SPE10_CTX_FACTS  Freeze the sector's own descriptive numbers for the verifier.
%
%   Sections 3.1 and 4.3 of the paper state facts about the sector itself, not about the
%   two routes: cell count, permeability contrast, injected pore volumes,
%   the layer window. Those come from spe10_ctx, which takes minutes to
%   build, so the verifier must not rebuild it on every run. This stores
%   them once, beside the route results, and the verifier reads the file.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

ctx = spe10_ctx();
k = ctx.model0.rock.perm(:, 1);

F = struct();
F.nCells   = ctx.model0.G.cells.num;
F.layers   = ctx.opt.layers;
F.permMin  = min(k);
F.permMax  = max(k);
F.permRatio = max(k) / max(min(k), eps);
F.PV       = ctx.PV;
F.OOIP     = ctx.OOIP;
F.injPV    = ctx.Qtot * ctx.T / ctx.PV;
F.nSteps   = numel(ctx.dts);
F.nInj     = sum(~ctx.isProd);
F.nProd    = sum(ctx.isProd);

save(fullfile(here, 'results', 'res_spe10_ctx.mat'), '-v7', '-struct', 'F');
fprintf('sector facts stored: %d cells, contrast %.3g, %.4f PV injected\n', ...
        F.nCells, F.permRatio, F.injPV);
end
