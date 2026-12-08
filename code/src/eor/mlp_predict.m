function [mu, sd] = mlp_predict(net, X)
%MLP_PREDICT  Ensemble mean and spread of the surrogate of Section 4.2.

Z = (X - net.mx) ./ net.sx;
P = zeros(size(X,1), net.nNet);
for k = 1:net.nNet
    P(:,k) = tanh(Z*net.W1{k} + net.b1{k}) * net.W2{k} + net.b2{k};
end
mu = mean(P, 2) * net.sy + net.my;
sd = std(P, 0, 2) * net.sy;
end
