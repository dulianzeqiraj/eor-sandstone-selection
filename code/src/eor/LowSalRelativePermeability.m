classdef LowSalRelativePermeability < BaseRelativePermeability
% Salinity interpolated relative permeability, Jerauld style.
%
% The transported concentration, carried by the polymer machinery and
% reinterpreted as salt, sets the weight between two curve families:
%
%   kr = theta(c) kr_HS + (1 - theta) kr_LS,
%   theta = (c - cLS) / (cHS - cLS), clamped to [0, 1],
%
% so at connate salinity the high salinity curves apply exactly, which is
% what makes the null test against the baseline exact, and full dilution
% reaches the declared low salinity family. The fluid supplies the four
% curve handles and the two anchor salinities; everything is a composition
% of AD safe operations.

    properties
    end

    methods
        function gp = LowSalRelativePermeability(model, varargin)
            gp@BaseRelativePermeability(model, varargin{:});
            f = model.fluid;
            % which transported species carries the salt: 'polymer' when the
            % method runs alone and cp is the tracer, 'surfactant' in the
            % combination, where cp carries real polymer and cs the salt
            if isfield(f, 'saltVar'), sv = f.saltVar; else, sv = 'polymer'; end
            gp = gp.dependsOn(sv, 'state');
            assert(all(isfield(f, {'krW_HS', 'krO_HS', 'krW_LS', 'krO_LS', ...
                                   'cHS', 'cLS'})), ...
                   'LowSalRelativePermeability: fluid lacks the salinity families');
        end

        function kr = evaluateOnDomain(prop, model, state)
            f = model.fluid;
            [sW, sO] = model.getProps(state, 'sw', 'so');
            if isfield(f, 'saltVar'), sv = f.saltVar; else, sv = 'polymer'; end
            c = model.getProps(state, sv);
            th = (c - f.cLS) ./ (f.cHS - f.cLS);
            th = min(max(th, 0), 1);
            krW = th .* f.krW_HS(sW) + (1 - th) .* f.krW_LS(sW);
            krO = th .* f.krO_HS(sO) + (1 - th) .* f.krO_LS(sO);
            kr = {krW, krO};
        end
    end
end
