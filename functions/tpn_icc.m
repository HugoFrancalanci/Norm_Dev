function r = tpn_icc(X, alpha)
% TPN_ICC  Coefficients de corrélation intraclasse (McGraw & Wong 1996 ;
% nomenclature Shrout & Fleiss 1979 ; interprétation Koo & Li 2016).
%
% X : [n sujets x k répétitions]. Les lignes incomplètes sont retirées.
%
% r.ICC21 : ICC(2,1) effets aléatoires, accord absolu, mesure unique
%           (sensible aux biais systématiques entre répétitions, p. ex.
%           fatigue ou apprentissage)
% r.ICC31 : ICC(3,1) effets mixtes, cohérence, mesure unique
% r.*_IC  : intervalle de confiance à (1-alpha)
% r.SEM   : erreur standard de mesure = sqrt(MSE), unité de X
% r.CVintra : moyenne des CV intra-sujet (%) = SD(répétitions)/moyenne
% r.n, r.k

if nargin < 2, alpha = 0.05; end
X = X(all(~isnan(X), 2), :);
[n, k] = size(X);
r = struct('n', n, 'k', k, 'ICC21', NaN, 'ICC21_IC', [NaN NaN], ...
    'ICC31', NaN, 'ICC31_IC', [NaN NaN], 'SEM', NaN, 'CVintra', NaN);
if n < 3 || k < 2, return, end

moy = mean(X(:));
SSR = k * sum((mean(X, 2) - moy).^2);      % sujets (lignes)
SSC = n * sum((mean(X, 1) - moy).^2);      % répétitions (colonnes)
SST = sum((X(:) - moy).^2);
SSE = SST - SSR - SSC;
MSR = SSR / (n - 1);
MSC = SSC / (k - 1);
MSE = SSE / ((n - 1) * (k - 1));

% ICC(3,1)
r.ICC31 = (MSR - MSE) / (MSR + (k - 1) * MSE);
F = MSR / MSE;
FL = F / finv(1 - alpha/2, n - 1, (n - 1) * (k - 1));
FU = F * finv(1 - alpha/2, (n - 1) * (k - 1), n - 1);
r.ICC31_IC = [(FL - 1) / (FL + k - 1), (FU - 1) / (FU + k - 1)];

% ICC(2,1)
icc = (MSR - MSE) / (MSR + (k - 1) * MSE + k * (MSC - MSE) / n);
r.ICC21 = icc;
a = k * icc / (n * (1 - icc));
b = 1 + k * icc * (n - 1) / (n * (1 - icc));
v = (a * MSC + b * MSE)^2 / ((a * MSC)^2 / (k - 1) + (b * MSE)^2 / ((n - 1) * (k - 1)));
Fs = finv(1 - alpha/2, n - 1, v);
Fi = finv(1 - alpha/2, v, n - 1);
r.ICC21_IC = [n * (MSR - Fs * MSE) / (Fs * (k * MSC + (k * n - k - n) * MSE) + n * MSR), ...
              n * (Fi * MSR - MSE) / (k * MSC + (k * n - k - n) * MSE + n * Fi * MSR)];

r.SEM = sqrt(MSE);
r.CVintra = mean(100 * std(X, 0, 2) ./ mean(X, 2));
end
