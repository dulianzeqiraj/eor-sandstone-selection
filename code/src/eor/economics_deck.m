function E = economics_deck()
%ECONOMICS_DECK  The declared price and cost deck, one entry per method.
%
%   Assumed figures, inputs of the study, in present day US dollars, chosen
%   inside publicly quoted ranges and not calibrated. Every method carries its own cost structure,
%   so the NPV objective prices what that method actually consumes. Nothing
%   here is a result; the repricing exercise of the Supplementary Material
%   changes the oil price and the cost of produced water.

bbl = 0.158987;               % m3 per barrel

E = struct();
E.oil_usd_m3     = 70 / bbl;  % oil price, 70 USD/bbl              [assumed]
E.disc_yr        = 0.10;      % annual discount rate               [assumed]
E.winj_usd_m3    = 0.50/bbl;  % injection water, 0.50 USD/bbl      [assumed]
E.wprod_usd_m3   = 1.50/bbl;  % produced water handling, 1.50 USD/bbl [assumed]

% per method consumables
E.polymer_usd_kg    = 3.0;    % HPAM delivered                     [assumed]
E.surfactant_usd_kg = 5.0;    % for the SP stage                   [assumed]
E.co2_usd_t         = 35;     % purchased CO2, for the WAG stage   [assumed]
E.lowsal_usd_m3     = 0.20/bbl; % desalination premium on injection [assumed]

E.horizon_fixed  = true;      % fixed horizon, no economic limit model
end
