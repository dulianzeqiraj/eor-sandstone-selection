function [npv, parts] = npv_from_rates(t, qo, qwi, qwp, mPolyRate, E)
%NPV_FROM_RATES  Discounted value of a production stream under the deck.
%
%   [npv, parts] = npv_from_rates(t, qo, qwi, qwp, mPolyRate, E) integrates
%   oil revenue minus injection, produced water handling, and polymer cost,
%   discounted continuously at the deck's annual rate. All inputs in SI:
%   t seconds (edges of intervals as cumulative time), rates in m3/s except
%   mPolyRate in kg/s, on the intervals between consecutive t entries.
%
%   Returns the NPV in USD and the undiscounted parts for reporting.

yr = 365.25 * 86400;
tE = t(:);
dt = diff([0; tE]);
tm = tE - dt/2;                          % interval midpoints
disc = exp(-E.disc_yr * tm / yr);

rev  = E.oil_usd_m3   * sum(qo(:)  .* dt .* disc);
cwi  = E.winj_usd_m3  * sum(qwi(:) .* dt .* disc);
cwp  = E.wprod_usd_m3 * sum(qwp(:) .* dt .* disc);
cpol = E.polymer_usd_kg * sum(mPolyRate(:) .* dt .* disc);

npv = rev - cwi - cwp - cpol;
parts = struct('revenue', rev, 'water_inj', cwi, 'water_prod', cwp, ...
               'polymer', cpol, ...
               'oil_m3', sum(qo(:).*dt), 'poly_kg', sum(mPolyRate(:).*dt));
end
