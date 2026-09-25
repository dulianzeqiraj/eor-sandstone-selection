function Cc = eor_topsis(X, w)
%EOR_TOPSIS  Closeness to the ideal point over a membership matrix.
%
%   Cc = eor_topsis(X, w) ranks the rows of X (methods) against the columns
%   (criteria) under weights w. X here holds memberships in [0,1], all
%   benefit type by construction, so no cost criterion flipping is needed.
%   Rows that are entirely zero (gated out) return closeness zero.
%
%   Hwang and Yoon (1981).

[nm, nc] = size(X);
w = w(:)' / sum(w);
V = X .* repmat(w, nm, 1);

ideal = max(V, [], 1);
anti  = min(V, [], 1);

dplus  = sqrt(sum((V - repmat(ideal, nm, 1)).^2, 2));
dminus = sqrt(sum((V - repmat(anti,  nm, 1)).^2, 2));

Cc = zeros(nm, 1);
ok = (dplus + dminus) > 0;
Cc(ok) = dminus(ok) ./ (dplus(ok) + dminus(ok));
end
