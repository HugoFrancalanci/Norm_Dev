function [R, RT] = tpn_valeurs_reference(A, cfg)
% TPN_VALEURS_REFERENCE  Valeur de normalisation (dénominateur) de chaque
% méthode, par sujet et par capteur, + valeurs par tâche.
%
% R (une ligne par sujet x méthode x capteur) :
%   'batterie' : max de pic_uV sur toutes les tâches et répétitions du bloc
%                -> source = tâche_répétition ayant donné le maximum
%   'pic'      : moyenne de pic_uV sur les essais du bloc (PeakTask)
%   'moyenne'  : moyenne de rmsEssai_uV sur les essais du bloc (MeanTask)
%   'tache'    : max de pic_uV sur les répétitions de la tâche cible du
%                muscle (cfg.tacheMuscle) dans le bloc
%
% RT (une ligne par sujet x bloc x tâche x capteur) :
%   max_uV : max de pic_uV sur les répétitions
%   moy_uV : moyenne de pic_uV sur les répétitions
%   cv_pct : coefficient de variation entre répétitions (%)
%   nRep   : nombre de répétitions disponibles

A = A(A.qcInclus, :);
sujets = unique(A.sujet);
nC = numel(cfg.capteurs);

% --- Méthodes ---------------------------------------------------------------
c = {};
for m = 1:numel(cfg.methodes)
    M = cfg.methodes(m);
    for s = 1:numel(sujets)
        for k = 1:nC
            sel = strcmp(A.sujet, sujets{s}) & strcmp(A.bloc, M.bloc) & ...
                A.capteur == cfg.capteurs(k);
            n = nnz(sel);
            v = NaN; src = '';
            if n > 0
                a = A(sel, :);
                switch M.valeur
                    case 'batterie'
                        [v, j] = max(a.pic_uV);
                        src = sprintf('%s_%d', a.tache{j}, a.rep(j));
                    case 'pic'
                        v = mean(a.pic_uV);
                        src = sprintf('moyenne de %d essais', n);
                    case 'moyenne'
                        v = mean(a.rmsEssai_uV);
                        src = sprintf('moyenne de %d essais', n);
                    case 'tache'
                        tm = tpn_tache_muscle(cfg, M.bloc, k);
                        a = a(strcmp(a.tache, tm), :);
                        n = height(a);
                        if n > 0
                            [v, j] = max(a.pic_uV);
                            src = sprintf('%s_%d', a.tache{j}, a.rep(j));
                        else
                            src = sprintf('aucun essai %s', tm);
                        end
                    otherwise
                        error('tpn:methode', 'Valeur inconnue : %s', M.valeur);
                end
            end
            c(end+1, :) = {sujets{s}, M.id, cfg.capteurs(k), v, src, n}; %#ok<AGROW>
        end
    end
end
R = cell2table(c, 'VariableNames', ...
    {'sujet', 'methode', 'capteur', 'valeur_uV', 'source', 'nEssais'});

% Contrôle qualité de la référence : rapport au plancher de bruit du
% capteur (une référence proche du bruit rend la normalisation invalide)
[tf, loc] = ismember(strcat(R.sujet, '|', string(R.capteur)), ...
    strcat(A.sujet, '|', string(A.capteur)));
R.plancher_uV = nan(height(R), 1);
R.plancher_uV(tf) = A.plancher_uV(loc(tf));
R.snrRef = R.valeur_uV ./ R.plancher_uV;
R.qcRef = R.snrRef < cfg.qc.snrMin;

% --- Valeurs par tâche --------------------------------------------------------
[G, gs, gb, gt, gc] = findgroups(A.sujet, A.bloc, A.tache, A.capteur);
RT = table(gs, gb, gt, gc, 'VariableNames', {'sujet', 'bloc', 'tache', 'capteur'});
RT.max_uV = splitapply(@max, A.pic_uV, G);
RT.moy_uV = splitapply(@mean, A.pic_uV, G);
RT.cv_pct = splitapply(@(x) 100 * std(x) / mean(x), A.pic_uV, G);
RT.nRep   = splitapply(@numel, A.pic_uV, G);
end
