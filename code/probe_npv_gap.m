function probe_npv_gap()
%PROBE_NPV_GAP  Why the base realization's combination dNPV sits above the members.
%
%   The band preview showed the base at +36.66 MUSD against a member maximum
%   of +34.88, while its recovery increment sits inside the members' range.
%   A difference of increments can come from the level of the null or from
%   the level of the combination run, and those have different meanings, so
%   this prints the levels rather than the deltas. Reads stored results only,
%   runs nothing, writes nothing.

here = fileparts(mfilename('fullpath'));
cd(here);
res = @(f) load(fullfile(here, 'results', f));

L = res('res_lowsal.mat'); L = L.R;
C = res('res_combo.mat');  C = C.R;
d = dir(fullfile(here, 'results', 'res_ens_r*.mat'));

fprintf('=== LEVELS, not increments (MUSD and m3) ===\n');
fprintf('%-8s %12s %12s %12s %12s %12s\n', ...
        'case', 'npvNull', 'npvLS', 'npvC', 'NpNull', 'NpC');
fprintf('%-8s %12.4f %12.4f %12.4f %12.0f %12.0f\n', 'base', ...
        L.npvNull/1e6, L.npvLS/1e6, C.npvC/1e6, L.NpNull, C.NpC);
nm = numel(d);
nulls = zeros(nm,1); combos = zeros(nm,1); npn = zeros(nm,1); npc = zeros(nm,1);
polykg = zeros(nm,1); reals = zeros(nm,1);
for i = 1:nm
    S = load(fullfile(d(i).folder, d(i).name)); S = S.R;
    reals(i) = S.realization;
    nulls(i) = S.npvNull; combos(i) = S.npvC;
    npn(i) = S.NpNull; npc(i) = S.NpC; polykg(i) = S.poly_kg;
    fprintf('r%-7d %12.4f %12.4f %12.4f %12.0f %12.0f\n', S.realization, ...
            S.npvNull/1e6, S.npvLS/1e6, S.npvC/1e6, S.NpNull, S.NpC);
end

fprintf('\n=== THE DECOMPOSITION, base minus member median ===\n');
dNull = (L.npvNull - median(nulls))/1e6;
dComb = (C.npvC   - median(combos))/1e6;
fprintf('null level   : base - median member = %+8.4f MUSD\n', dNull);
fprintf('combo level  : base - median member = %+8.4f MUSD\n', dComb);
fprintf('their difference explains the increment gap: %+8.4f MUSD\n', dComb - dNull);
fprintf('increment gap measured directly            : %+8.4f MUSD\n', ...
        (C.dNPV - median(combos - nulls))/1e6);

fprintf('\n=== THE OIL, same decomposition (m3) ===\n');
fprintf('null oil     : base - median member = %+8.0f m3\n', L.NpNull - median(npn));
fprintf('combo oil    : base - median member = %+8.0f m3\n', C.NpC   - median(npc));
fprintf('OOIP base %.6g, member OOIP spread %.6g to %.6g\n', C.OOIP, 0, 0);

fprintf('\n=== THE COST TERMS OF THE BASE COMBINATION RUN ===\n');
fprintf('polymer bill %.4f MUSD (%.1f t), desalination premium %.4f MUSD\n', ...
        C.polyBill/1e6, C.poly_kg/1000, C.premium_MUSD);
fprintf('water injected %.6g m3 over %d steps\n', sum(C.qwi .* C.dt), numel(C.dt));
fprintf('member polymer tonnage: min %.1f  med %.1f  max %.1f t\n', ...
        min(polykg)/1000, median(polykg)/1000, max(polykg)/1000);

fprintf('\n=== WATER CYCLE, measured where stored (members from 13 Aug carry winj/wprod) ===\n');
fprintf('base combo: winj %.6g m3, wprod n/a here (see res_combo qw series)\n', sum(C.qwi .* C.dt));
for i = 1:nm
    S = load(fullfile(d(i).folder, d(i).name)); S = S.R;
    if isfield(S, 'winj')
        fprintf('r%-3d winj [null ls combo] %10.0f %10.0f %10.0f | wprod %10.0f %10.0f %10.0f m3\n', ...
                S.realization, S.winj, S.wprod);
    else
        fprintf('r%-3d (para 13 gushtit: vetem poly_kg, winj i nxjerre %.6g m3)\n', ...
                S.realization, S.poly_kg / C.P.cinj_poly);
    end
end

fprintf('\n=== THE CROSS RUN SUBTRACTION, stated ===\n');
fprintf(['run_combo subtracts the null stored by run_lowsal, so the base\n' ...
         'increment crosses two runs; run_ensemble computes its own null in\n' ...
         'the same script and the same build. If the two nulls differ, the\n' ...
         'base increment is not measured the same way as the members.\n']);
fprintf('base null Np %.6g m3 vs member null median %.6g m3, gap %.3f%%\n', ...
        L.NpNull, median(npn), 100*(L.NpNull - median(npn))/median(npn));
end
