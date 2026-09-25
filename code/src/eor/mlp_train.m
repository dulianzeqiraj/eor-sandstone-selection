function net = mlp_train(X, y, opts)
%MLP_TRAIN  A small multilayer perceptron ensemble, no toolbox required.
%
%   net = mlp_train(X, y, opts) fits the map of Section 8.2, one hidden
%   layer with tanh units, squared loss with an L2 penalty, trained by Adam
%   on standardized inputs and outputs. Several independently initialized
%   networks are fitted and their mean is the prediction, their spread the
%   uncertainty the trust gate reads.
%
%   The implementation is deliberately self contained: a published workflow
%   should not depend on which toolboxes a reader happens to license, and
%   at the training set sizes this experiment can afford, a large framework
%   would add nothing but a dependency.
%
%   opts fields, all optional: nHidden, nNet, epochs, lambda, lr, seed.

if nargin < 3, opts = struct(); end
g = @(f, d) getfielddef(opts, f, d);
nH   = g('nHidden', 8);
nNet = g('nNet', 5);
nEp  = g('epochs', 4000);
lam  = g('lambda', 1e-3);
lr   = g('lr', 0.02);
seed = g('seed', 7);

net.mx = mean(X, 1); net.sx = std(X, 0, 1); net.sx(net.sx == 0) = 1;
net.my = mean(y);    net.sy = std(y);       if net.sy == 0, net.sy = 1; end
Z = (X - net.mx) ./ net.sx;
t = (y - net.my) / net.sy;
[n, d] = size(Z);

net.W1 = cell(nNet,1); net.b1 = cell(nNet,1);
net.W2 = cell(nNet,1); net.b2 = cell(nNet,1);
net.loss = zeros(nNet,1);

for k = 1:nNet
    rng(seed + k);
    W1 = randn(d, nH) * sqrt(2/(d+nH));  b1 = zeros(1, nH);
    W2 = randn(nH, 1) * sqrt(2/(nH+1));  b2 = 0;
    m = {zeros(size(W1)), zeros(size(b1)), zeros(size(W2)), 0};
    v = m;
    b1a = 0.9; b2a = 0.999; eps0 = 1e-8;
    for it = 1:nEp
        H = tanh(Z*W1 + b1);
        p = H*W2 + b2;
        r = p - t;
        dW2 = H'*r/n + lam*W2;         db2 = sum(r)/n;
        dH  = (r*W2') .* (1 - H.^2);
        dW1 = Z'*dH/n + lam*W1;        db1 = sum(dH,1)/n;
        gr = {dW1, db1, dW2, db2};
        pr = {W1, b1, W2, b2};
        for q = 1:4
            m{q} = b1a*m{q} + (1-b1a)*gr{q};
            v{q} = b2a*v{q} + (1-b2a)*gr{q}.^2;
            mh = m{q}/(1-b1a^it);  vh = v{q}/(1-b2a^it);
            pr{q} = pr{q} - lr*mh./(sqrt(vh)+eps0);
        end
        [W1, b1, W2, b2] = deal(pr{:});
    end
    net.W1{k} = W1; net.b1{k} = b1; net.W2{k} = W2; net.b2{k} = b2;
    net.loss(k) = mean((tanh(Z*W1 + b1)*W2 + b2 - t).^2);
end
net.nNet = nNet;
end

function v = getfielddef(s, f, d)
if isfield(s, f), v = s.(f); else, v = d; end
end
