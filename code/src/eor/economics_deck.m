function E = economics_deck()
%ECONOMICS_DECK  The declared price and cost deck, one entry per method.
%
%   Synthetic but realistic figures, all DECLARED INPUTS of the study, in
%   present day US dollars, chosen inside publicly quoted ranges and flagged
%   for the calibration pass. Every method carries its own cost structure,
%   so the NPV objective prices what that method actually consumes. Nothing
%   here is a result; the deck ships with the code and the sensitivity sweep
%   of the article varies it.

bbl = 0.158987;               % m3 per barrel

E = struct();
E.oil_usd_m3     = 70 / bbl;  % oil price, 70 USD/bbl              [CALIBRATE]
E.disc_yr        = 0.10;      % annual discount rate               [CALIBRATE]
E.winj_usd_m3    = 0.50/bbl;  % injection water, 0.50 USD/bbl      [CALIBRATE]
E.wprod_usd_m3   = 1.50/bbl;  % produced water handling, 1.50 USD/bbl [CALIBRATE]

% per method consumables
E.polymer_usd_kg    = 3.0;    % HPAM delivered                     [CALIBRATE]
E.surfactant_usd_kg = 5.0;    % for the SP stage                   [CALIBRATE]
E.co2_usd_t         = 35;     % purchased CO2, for the WAG stage   [CALIBRATE]
E.lowsal_usd_m3     = 0.20/bbl; % desalination premium on injection [CALIBRATE]

E.horizon_fixed  = true;      % fixed horizon, no economic limit model
end
