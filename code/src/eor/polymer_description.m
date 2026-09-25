function [fp, P] = polymer_description(f)
%POLYMER_DESCRIPTION  The declared polymer description of this study.
%
%   [fp, P] = polymer_description(f) takes the reservoir fluid f and returns
%   it extended with the polymer fields the ad-eor model reads, plus the
%   parameter struct P for reporting. This is the single source of the
%   polymer description: the wiring probe and the production runs both call
%   it, so they cannot drift apart.
%
%   Every value is a DECLARED INPUT of the study, chosen inside the HPAM
%   ranges discussed by Sheng (2011), and flagged for the calibration pass.
%   Nothing downstream treats these as measurements.

P = struct();
P.c_inj   = 3.0;      % injected concentration, kg/m3            [CALIBRATE]
P.muMult  = 20;       % water viscosity multiplier at c_inj      [CALIBRATE]
P.adsMax  = 50e-6;    % maximum adsorption, kg polymer/kg rock   [CALIBRATE]
P.bLang   = 10;       % Langmuir slope, m3/kg                    [CALIBRATE]
P.rhoRock = 2650;     % rock grain density, kg/m3
P.dps     = 0.05;     % dead pore space fraction                 [CALIBRATE]
P.rrf     = 1.3;      % residual resistance factor               [CALIBRATE]
P.mixPar  = 1.0;      % Todd Longstaff mixing parameter

fp = f;
fp.cpmax   = P.c_inj;
fp.muWMult = @(c) 1 + (P.muMult - 1) .* (c ./ P.c_inj);
fp.ads     = @(c) P.adsMax .* (P.bLang .* c) ./ (1 + P.bLang .* c);
fp.adsMax  = P.adsMax;
fp.adsInx  = 1;
fp.dps     = P.dps;
fp.rrf     = P.rrf;
fp.mixPar  = P.mixPar;
fp.rhoR    = P.rhoRock;
end
