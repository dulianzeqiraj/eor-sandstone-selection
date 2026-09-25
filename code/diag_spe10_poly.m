function diag_spe10_poly()
%DIAG_SPE10_POLY  Where does polymer enter OilWaterPolymerModel, if at all.
%
%   The wiring probe read the base Viscosity property and saw no polymer
%   effect on the SPE10 sector. That can mean a dead coupling or the wrong
%   property for this class: the Egg runs use the generic class, where the
%   multiplier decorates Viscosity itself; the legacy polymer class may
%   apply it in the mobility instead. This prints both, plus the state
%   function groupings, and decides which of the two stories is true.

here = fileparts(mfilename('fullpath'));
cd(here);
addpath(genpath(fullfile(here, 'src')));

ctx = spe10_ctx();
fprintf('model class: %s\n', class(ctx.model));

W = ctx.W0;
for i = 1:numel(W), W(i).cp = 0; end
for i = ctx.inj(:)', W(i).cp = ctx.P.c_inj; end
forces = ctx.model.getValidDrivingForces();
forces.W = W;
mv = ctx.model.validateModel(forces);

mid = @(st) setfield(st, 's', repmat([0.5, 0.5], size(st.s, 1), 1)); %#ok<SFLD>
stA = mv.validateState(mid(ctx.state0));
stB = mid(ctx.state0);
stB.cp(:) = ctx.P.c_inj;
stB.cpmax(:) = ctx.P.c_inj;
stB = mv.validateState(stB);

muA = mv.getProps(stA, 'Viscosity');
muB = mv.getProps(stB, 'Viscosity');
fprintf('base Viscosity ratio, water: %.4g\n', ...
        max(value(muB{1}) ./ value(muA{1})));

mobA = mv.getProps(stA, 'Mobility');
mobB = mv.getProps(stB, 'Mobility');
fprintf('Mobility ratio, water (B/A): min %.4g  (polymer live if well below 1)\n', ...
        min(value(mobB{1}) ./ value(mobA{1})));

% the property groups and any polymer named state functions
fp = mv.FlowPropertyFunctions;
fprintf('\nFlowPropertyFunctions of the class:\n');
disp(fp.getNamesOfStateFunctions());
end
