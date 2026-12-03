function cfg = config_local(cfg)
% CONFIG_LOCAL  Réglages propres à ce poste (modèle).
%
% Installation : copier ce fichier en config_local.m (même dossier), puis
% remplacer le chemin ci-dessous par celui de votre dossier SAIN.
% config_local.m est exclu de Git (.gitignore) : chacun garde son chemin.
%
% Tout autre paramètre de config_TPN1.m peut aussi être remplacé ici,
% par exemple cfg.figuresQC = false;

cfg.dataRoot = 'C:\chemin\vers\TPN1_Normalisation_EMG\SAIN';
end
