function seed_verified_library()
%SEED_VERIFIED_LIBRARY  Put the already verified NPV design into the library.
%
%   One time bridge: the 1.2 PV at half concentration design was verified
%   before the library existed. This reads its stored result and files it,
%   so the reuse check and the future surrogate training see it. Running it
%   twice is harmless, the duplicate check refuses the second copy.

here = fileparts(mfilename('fullpath'));
f = fullfile(here, 'results', 'res_npv_polymer.mat');
if ~exist(f, 'file'), fprintf('nothing to seed\n'); return; end
S = load(f); R = S.R;
entry = struct('slugPV', R.slugPV, 'cfrac', R.cfrac, 'c_inj', R.c_inj, ...
               'Np', R.NpVerified, 'dNp', R.dNp_vs_null, 'npv', R.npvVerified, ...
               'dNPV', R.dNPV, 'poly_kg', R.poly_kg, ...
               'stamp', 'seeded from res_npv_polymer');
vlib = fullfile(here, 'results', 'verified_designs.mat');
if exist(vlib, 'file')
    VL = load(vlib); VD = VL.VD;
    if any(abs([VD.slugPV] - entry.slugPV) < 1e-9 & ...
           abs([VD.cfrac]  - entry.cfrac)  < 1e-9)
        fprintf('already in the library\n'); return
    end
    VD(end+1) = entry;
else
    VD = entry;
end
save(vlib, '-v7', 'VD');
fprintf('library seeded: slug %.1f PV, c %.2f, dNPV %+.4g MUSD\n', ...
        entry.slugPV, entry.cfrac, entry.dNPV/1e6);
end
