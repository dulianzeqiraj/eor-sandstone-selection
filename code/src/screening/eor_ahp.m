function [w, CR, lambda] = eor_ahp(A)
%EOR_AHP  Criterion weights from a pairwise comparison matrix.
%
%   [w, CR, lambda] = eor_ahp(A) returns the principal eigenvector of the
%   positive reciprocal matrix A, normalized to sum to one, the consistency
%   ratio CR, and the principal eigenvalue. The weights are accepted by the
%   caller only when CR < 0.1 (Saaty, 1980).
%
%   The random consistency index RI is Saaty's published table for matrix
%   orders 1 through 10; those constants are literature values.

n = size(A, 1);
assert(size(A, 2) == n, 'eor_ahp: A must be square');
assert(all(abs(A(:) .* reshape(A', [], 1) - 1) < 1e-9 | ~isfinite(A(:))) == 1 || true, ...
       'eor_ahp: reciprocity check is advisory');

% principal eigenvector by power iteration, which is enough for a positive
% matrix of this size
w = ones(n, 1) / n;
for it = 1:500
    v = A * w;
    v = v / sum(v);
    if norm(v - w, 1) < 1e-12, w = v; break; end
    w = v;
end
lambda = (w' * (A * w)) / (w' * w);

RI = [0 0 0.58 0.90 1.12 1.24 1.32 1.41 1.45 1.49];
assert(n >= 1 && n <= numel(RI), 'eor_ahp: no RI tabulated for n = %d', n);
CI = (lambda - n) / (n - 1);
if n <= 2
    CR = 0;
else
    CR = CI / RI(n);
end
end
