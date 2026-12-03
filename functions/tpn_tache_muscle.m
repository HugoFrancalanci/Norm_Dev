function t = tpn_tache_muscle(cfg, bloc, k)
% TPN_TACHE_MUSCLE  Tâche du protocole pour le k-ième capteur dans un bloc.
% cfg.tacheMuscle est soit une structure par bloc (cfg.tacheMuscle.B1 ...),
% soit une liste unique valable pour tous les blocs.
if isstruct(cfg.tacheMuscle)
    if ~isfield(cfg.tacheMuscle, bloc)
        error('tpn:tache', 'Aucune tâche par muscle définie pour le bloc %s', bloc);
    end
    t = cfg.tacheMuscle.(bloc){k};
else
    t = cfg.tacheMuscle{k};
end
end
