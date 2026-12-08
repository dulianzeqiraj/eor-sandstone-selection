classdef OilWaterLowSalModel < GenericSurfactantPolymerModel
% Low salinity waterflooding assembled on the generic framework.
%
% The first assembly rode the legacy polymer class, and the verification
% pair exposed it: the low salinity case reproduced the null to nineteen
% milliliters of oil, because the legacy equations read fluid.krW directly
% and never consult the state function groupings where the salinity
% interpolation lived. The generic framework does consult them, and the
% species bisection of the surfactant tests (probe_sp_bisect) found this
% configuration, generic class with only the polymer species active, as
% stable. So: generic class, surfactant neutralized in the fluid, polymer
% neutralized into a passive salt tracer, and the relative permeability
% swapped for the salinity interpolated family AFTER the parent has built
% its groupings.

    methods
        function model = OilWaterLowSalModel(G, rock, fluid, varargin)
            model = model@GenericSurfactantPolymerModel(G, rock, fluid, ...
                        'water', true, 'oil', true, 'gas', false, varargin{:});
        end

        function model = setupStateFunctionGroupings(model, varargin)
            model = setupStateFunctionGroupings@GenericSurfactantPolymerModel(model, varargin{:});
            model = model.installLowSalRelPerm();
        end

        function model = validateModel(model, varargin)
            % the groupings can be populated on more than one path, and a
            % populated grouping makes the setup override a no op; hooking
            % after the parent's validateModel guarantees the swap is live
            % on the exact object the simulator uses
            model = validateModel@GenericSurfactantPolymerModel(model, varargin{:});
            model = model.installLowSalRelPerm();
        end

        function model = installLowSalRelPerm(model)
            fp = model.FlowPropertyFunctions;
            if isempty(fp), return; end
            fp = fp.setStateFunction('RelativePermeability', ...
                                     LowSalRelativePermeability(model));
            model.FlowPropertyFunctions = fp;
        end
    end
end
