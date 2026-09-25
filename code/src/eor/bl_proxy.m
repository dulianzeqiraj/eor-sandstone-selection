function out = bl_proxy(pxy, design)
%BL_PROXY  Millisecond forecast of the Egg flood from reduced physics.
%
%   out = bl_proxy(pxy, design) evaluates a waterflood or polymer slug design
%   in fractions of a second, using the classical chain: flow diagnostics
%   decompose the field into injector producer pairs, the F Phi curve of each
%   pair decomposes it into parallel streamtubes, and each streamtube carries
%   the Buckley Leverett Welge solution built numerically from the model's
%   own relative permeability and viscosity functions. Polymer enters through
%   the modified fractional flow, viscosified water during the slug, with an
%   adsorption retardation delay and a single chase degradation knob.
%
%   pxy comes from bl_proxy_setup, which reads everything from the real model
%   and the real diagnostics, so this proxy contains no number typed from
%   memory. Its two calibration knobs are fitted to full resolution runs by
%   bl_proxy_calibrate and their values ship with the results.
%
%   HONESTY BOUNDARY: this function exists to SEARCH. Nothing it returns is
%   ever reported as a result; the design it nominates goes to one full
%   resolution verification, and only that number enters the article.
%
%   design fields:
%     .mode    'water' or 'polymer'
%     .slugPV  slug size in pore volumes injected      (polymer only)
%     .cfrac   injected concentration as a fraction of the declared c_inj
%     .tD_end  horizon in pore volumes injected
%
%   out fields: RF at the horizon, RF trajectory on the tD grid, and the
%   dimensionless breakthrough of each tube for diagnostics.

S   = pxy.S;            % saturation grid
muO = pxy.muO;
muW = pxy.muW;

% fractional flow at a given water viscosity multiplier
    function f = fw(mult)
        lw = pxy.krW ./ (muW * mult);
        lo = pxy.krO ./ muO;
        f  = lw ./ (lw + lo);
    end

% Welge construction, numeric: shock from connate, spreading wave above
    function [tDb, RFofTD] = welge(mult, tD)
        f = fw(mult);
        swc = pxy.swc;
        sor = pxy.sor;
        movable = S >= swc & S <= 1 - sor;
        slope = (f - 0) ./ max(S - swc, 1e-12);
        slope(~movable) = -inf;
        [sl_sh, ish] = max(slope);
        tDb = 1 / sl_sh;                      % breakthrough, PV injected
        dfds = gradient(f, S);
        RFofTD = zeros(size(tD));
        for a = 1:numel(tD)
            t = tD(a);
            if t <= tDb
                RFofTD(a) = t * (1 - fw_at(f, pxy.swc)) / (1 - swc - 0); %#ok<NASGU>
                RFofTD(a) = t / (1 - swc);    % all injected displaces oil pre BT
            else
                % Welge: find S at the outlet where 1/dfds = t
                cand = find(dfds > 0 & S >= S(ish));
                [~, ib] = min(abs(1 ./ max(dfds(cand), 1e-12) - t));
                Se = S(cand(ib));
                fe = f(cand(ib));
                Sbar = Se + t * (1 - fe);
                RFofTD(a) = (Sbar - swc) / (1 - swc);
            end
        end
        RFofTD = min(RFofTD, (1 - sor - swc) / (1 - swc));
    end

    function v = fw_at(f, s)
        v = interp1(S, f, s, 'linear', 'extrap');
    end

tD = linspace(1e-3, design.tD_end, 200);

switch design.mode
    case 'water'
        [~, RFw] = welge(1, tD);
        RFtube = @(td) interp1(tD, RFw, min(max(td, tD(1)), tD(end)), 'linear');
    case 'polymer'
        mult = 1 + (pxy.muMult - 1) * design.cfrac;
        [~, RFp] = welge(mult, tD);
        [~, RFw] = welge(1, tD);
        % adsorption retards the polymer front: the slug advances as if the
        % injected volume were smaller by the retardation factor
        retard = 1 + pxy.Dads * design.cfrac;
        slugEff = design.slugPV / retard;
        % after the slug, the chase keeps part of the polymer benefit; the
        % single knob gammaChase in [0,1] is calibrated to full runs
        g = pxy.gammaChase;
        clampT = @(td) min(max(td, tD(1)), tD(end));
        % fraction of everything injected so far that was polymer: equal to
        % one while the slug is still going in, decaying as the chase
        % dilutes it, which is the first order piston reading of a slug
        wSlug  = @(td) min(max(slugEff, 1e-9) ./ max(clampT(td), 1e-9), 1);
        RFtube = @(td) interp1(tD, RFw, clampT(td), 'linear') + ...
            (interp1(tD, RFp, clampT(td), 'linear') - ...
             interp1(tD, RFw, clampT(td), 'linear')) .* ...
            (g + (1 - g) .* wSlug(td));
    otherwise
        error('bl_proxy: unknown mode %s', design.mode);
end

% assemble: pairs, then tubes inside each pair by the F Phi decomposition;
% the trajectory comes from evaluating every tube at scaled horizons, which
% is what the NPV integration needs
nFr = 41;
fr = linspace(0, 1, nFr)';
RFt = zeros(nFr, 1);
bt = zeros(numel(pxy.pairVol), pxy.nTube);
for ip = 1:numel(pxy.pairVol)
    Vp = pxy.pairVol(ip);
    qp = pxy.pairRate(ip);
    for k = 1:pxy.nTube
        share = pxy.tubeF(k);     % throughput share of the tube
        vol   = pxy.tubePhi(k);   % volume share of the tube
        tDk = (qp * share) * pxy.tHorizon / max(Vp * vol, 1e-9);
        RFt = RFt + Vp * vol * RFtube(tDk * fr);
        bt(ip, k) = tDk;
    end
end
RFt = RFt / sum(pxy.pairVol);
out.RF = RFt(end);
out.tFrac = fr;
out.RFt = RFt;
out.tubes_tD = bt;
out.mode = design.mode;
end
