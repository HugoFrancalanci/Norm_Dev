function A = tpn_extraire_amplitudes(I, cfg)
% TPN_EXTRAIRE_AMPLITUDES  Amplitudes EMG de chaque essai inclus et capteur.
%
% Pour chaque essai (I.inclus) et chaque capteur, après tpn_pretraitement :
%   pic_uV      : maximum de la RMS glissante (fenêtre cfg.sig.fenetreRMS)
%                 -> valeur utilisée pour les contractions de référence
%   rmsEssai_uV : RMS du signal filtré sur tout l'essai (rogné)
%                 -> amplitude moyenne d'une tâche (MeanTask)
%   repos_uV    : percentile cfg.sig.prctileBruit de la RMS glissante
%                 (moment le plus calme de l'essai)
%   sature      : |signal brut| >= seuilSaturation * plageCapteur
% Contrôle qualité (par sujet x capteur) :
%   plancher_uV : plus petit repos_uV sur toute la session du sujet
%   snr         : pic_uV / plancher_uV ; drapeau qcSNR si < cfg.qc.snrMin
%
% Les résultats sont mis en cache (results/cache_amplitudes.mat) et
% réutilisés tant que la liste des essais et cfg.sig sont inchangés.

if ~exist(cfg.outDir, 'dir'), mkdir(cfg.outDir); end
fCache = fullfile(cfg.outDir, 'cache_amplitudes.mat');
J = I(I.inclus, :);
signature = jsonencode(struct('sig', cfg.sig, 'fichiers', {J.chemin}, ...
    'taches', {strcat(J.tache, '_', string(J.rep))}, 'capteurs', cfg.capteurs));

if cfg.utiliserCache && isfile(fCache)
    S = load(fCache, 'A', 'signature');
    if isfield(S, 'signature') && strcmp(S.signature, signature)
        A = controleQualite(S.A, cfg);
        fprintf('  Amplitudes lues dans le cache (%d essais).\n', height(J));
        return
    end
end

nC = numel(cfg.capteurs);
n = height(J);
pic = nan(n, nC); rmsE = nan(n, nC); repos = nan(n, nC); sat = false(n, nC);
fs = nan(n, 1); nEch = nan(n, 1);
seuil = cfg.sig.seuilSaturation * cfg.sig.plageCapteur;
t0 = tic;
for i = 1:n
    D = tpn_lire_delsys_csv(J.chemin{i}, cfg.capteurs);
    [x, r] = tpn_pretraitement(D.emg, D.fs, cfg.sig);
    pic(i, :)   = 1000 * max(r, [], 1);
    rmsE(i, :)  = 1000 * sqrt(mean(x.^2, 1));
    repos(i, :) = 1000 * prctile(r, cfg.sig.prctileBruit, 1);
    sat(i, :)   = any(abs(D.emg) >= seuil, 1);
    fs(i) = D.fs;
    nEch(i) = size(D.emg, 1);
    if mod(i, 50) == 0 || i == n
        fprintf('  %d/%d essais traités (%.0f s)\n', i, n, toc(t0));
    end
end

% --- Format long : une ligne par essai x capteur ---------------------------
idx = repelem((1:n)', nC);
cap = repmat(cfg.capteurs(:), n, 1);
A = table(J.sujet(idx), J.bloc(idx), J.tache(idx), J.rep(idx), J.fichier(idx), ...
    cap, reshape(pic', [], 1), reshape(rmsE', [], 1), reshape(repos', [], 1), ...
    reshape(sat', [], 1), fs(idx), nEch(idx), ...
    'VariableNames', {'sujet', 'bloc', 'tache', 'rep', 'fichier', 'capteur', ...
    'pic_uV', 'rmsEssai_uV', 'repos_uV', 'sature', 'fs', 'nEch'});

save(fCache, 'A', 'signature');
A = controleQualite(A, cfg);
end

% -------------------------------------------------------------------------
function A = controleQualite(A, cfg)
% Plancher de bruit par sujet x capteur, SNR et drapeaux d'exclusion.
G = findgroups(A.sujet, A.capteur);
plancher = splitapply(@min, A.repos_uV, G);
A.plancher_uV = plancher(G);
A.snr = A.pic_uV ./ A.plancher_uV;
A.qcSNR = A.snr < cfg.qc.snrMin;
A.qcInclus = true(height(A), 1);
if cfg.qc.exclureSNR,    A.qcInclus = A.qcInclus & ~A.qcSNR;  end
if cfg.qc.exclureSature, A.qcInclus = A.qcInclus & ~A.sature; end
end
