%% TPN1 - COMPARAISON DES MÉTHODES DE NORMALISATION EMG - GROUPE SAIN
% =========================================================================
% Projet : TPN1_Normalisation_EMG (PT02 Neurophysiologie)
% Contexte : « Validation multicentrique de méthodes alternatives de
%   normalisation EMG chez des patients à activation volontaire altérée en
%   post-chirurgical orthopédique ». Ce script traite le groupe SAIN, qui
%   sert de référence : chez le sujet sain, la MVC est réalisable et peut
%   servir d'étalon pour juger les méthodes alternatives.
%
% Lancer : exécuter ce fichier (F5). Paramètres : config_TPN1.m
%
% =========================================================================
%  A. PROTOCOLE D'ACQUISITION (reconstitué à partir des données)
% =========================================================================
% Source : en-têtes des CSV, projets Delsys (.delsys) et journaux de
% renommage (journal_renommage.csv) de chaque sujet. Aucune autre
% information (muscles, consignes, résistances) n'est présente dans les
% données : les champs correspondants sont à compléter dans config_TPN1.m.
% Muscles (fournis par l'équipe, 26/11/2026) : EMG1 tenseur du fascia lata,
% EMG2 droit fémoral, EMG3 vaste latéral, EMG4 vaste médial, EMG5 biceps
% fémoral, EMG6 semi-tendineux, EMG7 gastrocnémien latéral, EMG8
% gastrocnémien médial.
%
% Participants : 8 sujets sains, P01 à P08, une visite (V1) chacun,
%   du 18/11/2026 au 25/11/2026.
% Matériel : Delsys Trigno, logiciel Trigno Discover 2.0.1.3, 8 capteurs
%   EMG (EMG_1 à EMG_8, « sensor mode 40 »), mêmes capteurs (n° de série)
%   chez tous les sujets ; fréquence 2148,1481 Hz ; plage ±5,5 mV.
% Essais : enregistrements de 5 s (un seul essai plus long : P03 velo_1,
%   12,6 s). Aucun marqueur d'évènement ni commentaire n'a été saisi.
% Arborescence : <SAIN>/Pxx/<bloc>/<essai>.csv
%   V1_emg_norm_3   (B3)  : velo_1..n                       -> vélo
%   V1_emg_norm_1   (B1)  : 1flex, 1flex_RE, 1ext, 1ext_tot, 1abd, 1ank
%   V1_emg_norm_2   (B2)  : 2ext, 2ank, 2abd, 2flex
%   V1_emg_norm_MVC (MVC) : MVCext, MVCank, MVCabd, MVCflex
%   _sauvegarde_originaux : exports bruts Datas_emg_Pxx_n.csv avant
%                           renommage (non utilisés)
%
% Cadre du projet (document « Projet Normalisation EMG ») : proposer un
% cadre de normalisation sous-maximale quand la MVC est impossible ou non
% fiable ; critère central = répétabilité intra-session. Axes de recherche :
% (1) amplitude d'une séance à l'autre, (2) amplitude entre muscles ou
% entre sujets, (3) synergies musculaires (NNMF). Les données SAIN (une
% séance) couvrent l'axe 2 et la répétabilité intra-session ; les axes 1 et
% 3 ne sont pas encore traités.
% Correspondance avec la liste des méthodes du projet :
%   méthode 1 (isométrique, charge fixe absolue)  -> B1
%   méthode 2 (isométrique, charge fixe relative) -> B2
%   méthode 3 (dynamique sous-maximale)           -> B3 vélo unilatéral
%   méthode 4 (tâche elle-même, pic ou moyenne)   -> B3_pic / B3_moy
%   isoMMT3 (segment tenu contre la gravité)      -> non enregistré
%
% Méthodes de normalisation (protocole de l'équipe, 26/11/2026) :
%   B1  charge fixe absolue : poids de cheville 5 kg, maintien 3 à 5 s,
%       une position par muscle : TFL 1abd (décubitus latéral, 45°
%       d'abduction) ; RF 1ext (assis, genou à 60°) ; VL/VM 1ext_tot
%       (genou au plus près de l'extension) ; ST 1flex (debout, genou à
%       90°) ; BF 1flex_RE (idem en rotation externe) ; GL/GM 1ank
%       (décubitus ventral, genou à 30°, poids sur l'avant-pied)
%   B2  charge fixe relative : % de la force max de la jambe opposée
%       (25 % lors du test sur le 1er patient ; à confirmer chez les sains)
%   B3  fonctionnelle : vélo unilatéral
%   MVC contractions maximales (référence)
%
% Déroulé d'une session (ordre des horodatages, identique chez les 8 sujets) :
%   1. B3  vélo : 3 essais conservés (4 chez P01)
%   2. B1  : 6 tâches x 3 répétitions, dans l'ordre
%            flex -> flex_RE -> ext -> ext_tot -> abd -> ank
%            (~16 s entre deux débuts d'essai, soit ~11 s entre essais)
%   3. B2 et MVC alternés, tâche par tâche :
%            2ext -> MVCext -> 2ank -> MVCank -> 2abd -> MVCabd -> 2flex -> MVCflex
%            (3 répétitions par tâche ; au moins ~1 min entre deux MVC,
%            détail dans l'onglet Chronologie)
%   Particularités relevées :
%   - P02 : ni 2abd ni MVCabd ; MVCank enregistré avant 2ank.
%   - P04, P08 : un seul essai MVCflex.
%   - P01 : 2 MVCabd ; P05 : 2 MVCabd ; P06 : 5 essais 2ank.
%   - P07 : 10 fichiers copies exactes d'autres fichiers (1ext_RE = 1flex_RE,
%           1flex_tot = 1ext_tot, velo_4/5 = velo_2/3, 2ank_4/5 = 2ank_2/3)
%           -> détectés et exclus automatiquement (même horodatage).
%   - P05 : pas de 1flex ; 1ext_1..3 occupent la place de 1flex dans la
%           séquence et 1ext_*_2 celle de 1ext -> correction explicite et
%           justifiée dans config_TPN1.m (désactivable).
%
% =========================================================================
%  B. PROTOCOLE D'ANALYSE
% =========================================================================
% 1. Inventaire et nettoyage (tpn_inventaire)
%    Décodage des noms, lecture des en-têtes, corrections explicites,
%    suppression des doublons, signalement des tâches hors liste et des
%    conflits. Export de l'inventaire et de la chronologie de session.
%
% 2. Lecture et traitement du signal (tpn_lire_delsys_csv, tpn_pretraitement)
%    Colonnes associées par NUMÉRO de capteur (l'ordre d'export varie).
%    Retrait de l'offset -> Butterworth passe-bande 20-450 Hz, ordre 4,
%    phase nulle (filtfilt) -> rognage 0,1 s aux bords -> RMS glissante
%    centrée de 250 ms. Traitement IDENTIQUE pour tous les blocs (condition
%    de validité d'un rapport de normalisation).
%
% 3. Amplitudes par essai (tpn_extraire_amplitudes)
%    pic_uV : max de la RMS glissante ; rmsEssai_uV : RMS de l'essai entier ;
%    contrôle qualité : saturation, rapport signal/plancher de bruit.
%
% 4. Valeurs de référence par méthode (tpn_valeurs_reference)
%    MVC     : max sur toutes les MVC (batterie de 4 tests, 1 à 3 essais)
%    B1      : max des répétitions de la tâche du protocole pour le muscle
%    B2      : idem dans le bloc 2 (cfg.tacheMuscle)
%    (variantes de sensibilité : B1_bat, B2_bat = max sur toutes les tâches
%     du bloc ; MVC_t = MVC de la tâche du muscle)
%    B3_pic  : moyenne sur les essais du pic de RMS au vélo  (PeakTask)
%    B3_moy  : moyenne sur les essais de la RMS de l'essai  (MeanTask)
%    + valeurs par tâche (max et moyenne des répétitions, CV).
%
% 5. Critères de comparaison (tpn_analyses)
%    C1 Magnitude : chaque méthode en % de la MVC, par capteur ;
%       Wilcoxon apparié vs MVC (Holm par capteur) ; Friedman entre
%       méthodes alternatives + post-hoc Wilcoxon (Holm) ; comparaison
%       tâche par tâche (même nom de tâche, bloc vs MVC) ; tâche qui
%       produit le maximum de chaque capteur.
%    C2 Fiabilité intra-session : ICC(2,1) accord absolu et ICC(3,1)
%       cohérence (IC 95 %), SEM, CV intra-sujet, sur les 3 premières
%       répétitions ; par tâche et par méthode (valeur de la méthode
%       recalculée répétition par répétition).
%    C3 Validité convergente : Spearman entre méthodes (même classement
%       des sujets ?) et accord en ratio (Bland-Altman sur log10 : ratio
%       moyen et limites d'agrément à 95 %).
%    C4 Variabilité inter-individuelle : RMS moyenne de la tâche cible
%       (vélo) normalisée par chaque méthode ; CV et coefficient de
%       dispersion quartile entre sujets, comparés à l'EMG brute.
%       NB : une méthode qui réduit la variabilité n'est pas « meilleure »
%       en soi (Burden 2010 : compromis variabilité / fiabilité ; les
%       méthodes intra-tâche effacent l'information d'intensité).
%
% 6. Sorties (results/)
%    TPN1_resultats_SAIN.xlsx : un onglet par tableau (voir fin du script)
%    TPN1_resultats_SAIN.mat  : toutes les tables + cfg
%    TPN1_journal_SAIN.txt    : décisions de nettoyage et avertissements
%    figures/F1..F4 + figures/QC/QC_Pxx (pic RMS par essai et capteur)
%
% Limites à garder en tête : n = 8 (IC des ICC larges, puissance faible des
% tests) ; une seule session (pas de fiabilité inter-session) ; muscles et
% consignes non documentés dans les données.
%
% Références : Besomi et al. 2020 (CEDE, J Electromyogr Kinesiol) ;
% Burden 2010 (J Electromyogr Kinesiol 20:1023-35) ; Halaki & Ginn 2012
% (InTech, chap. 7) ; McGraw & Wong 1996 ; Koo & Li 2016.
% =========================================================================

clearvars; close all; clc;
racine = fileparts(mfilename('fullpath'));
if isempty(racine), racine = pwd; end
addpath(fullfile(racine, 'functions'));

cfg = config_TPN1();
if ~exist(cfg.outDir, 'dir'), mkdir(cfg.outDir); end
fprintf('=== TPN1 Normalisation EMG - groupe %s ===\n', cfg.groupe);

%% 1. Inventaire --------------------------------------------------------------
fprintf('\n[1/5] Inventaire des essais...\n');
[I, chrono, journal] = tpn_inventaire(cfg);
fprintf('  %d fichiers, %d inclus, %d sujets\n', height(I), nnz(I.inclus), ...
    numel(unique(I.sujet)));
disp(groupcounts(I, 'statut'));

%% 2-3. Traitement du signal et amplitudes ------------------------------------
fprintf('\n[2/5] Traitement du signal et amplitudes...\n');
A = tpn_extraire_amplitudes(I, cfg);
nSat = nnz(A.sature); nSNR = nnz(A.qcSNR);
fprintf(['  QC : %d essai-capteur saturés ; %d essai-capteur < %g x plancher de bruit\n' ...
    '       (attendu pour les capteurs non sollicités par une tâche)\n'], nSat, nSNR, cfg.qc.snrMin);
if nSat > 0
    journal{end+1} = sprintf('Saturation : %s', strjoin(unique(strcat( ...
        A.sujet(A.sature), '/', A.fichier(A.sature), '/EMG', string(A.capteur(A.sature)))), ', '));
end

%% 4. Valeurs de référence ------------------------------------------------------
fprintf('\n[3/5] Valeurs de référence par méthode...\n');
[R, RT] = tpn_valeurs_reference(A, cfg);
for i = find(R.qcRef)'
    journal{end+1} = sprintf(['Référence proche du bruit : %s %s EMG%d = %.1f µV ' ...
        '(%.1f x plancher)'], R.sujet{i}, R.methode{i}, R.capteur(i), ...
        R.valeur_uV(i), R.snrRef(i)); %#ok<SAGROW>
end
fprintf('  %d valeurs de référence < %g x plancher de bruit (voir journal)\n', ...
    nnz(R.qcRef), cfg.qc.snrMin);

%% 5. Analyses ---------------------------------------------------------------------
fprintf('\n[4/5] Analyses comparatives...\n');
S = tpn_analyses(A, R, RT, cfg);

% Aperçu console : médiane %MVC par méthode et capteur
apercu = unstack(S.magnitude(:, {'methode', 'capteur', 'mediane_pctMVC'}), ...
    'mediane_pctMVC', 'capteur', 'NewDataVariableNames', cfg.capteurLabels);
fprintf('\n  Médiane (%%MVC) de la valeur de référence :\n'); disp(apercu);
apercu = unstack(S.fiabiliteMethodes(:, {'methode', 'capteur', 'ICC21'}), ...
    'ICC21', 'capteur', 'NewDataVariableNames', cfg.capteurLabels);
fprintf('  Fiabilité intra-session ICC(2,1) :\n'); disp(apercu);

%% 6. Export ------------------------------------------------------------------------
fprintf('\n[5/5] Export...\n');
fx = fullfile(cfg.outDir, sprintf('TPN1_resultats_%s.xlsx', cfg.groupe));
if isfile(fx), delete(fx); end
Iexp = I; Iexp.chemin = [];
onglets = {
    'Inventaire',        Iexp
    'Chronologie',       chrono
    'Amplitudes_essais', A
    'Ref_methodes',      R
    'Ref_taches',        RT
    'C1_pctMVC',         S.pctMVC
    'C1_resume',         S.magnitude
    'C1_Friedman',       S.friedman
    'C1_posthoc',        S.posthoc
    'C1_tache_tache',    S.tacheParTacheResume
    'C1_origine_max',    S.origineMaxResume
    'C2_ICC_methodes',   S.fiabiliteMethodes
    'C2_ICC_taches',     S.fiabiliteTaches
    'C3_validite',       S.validite
    'C4_variabilite',    S.variabilite
    'C4_valeurs',        S.tacheCibleNormalisee
    'C5_comparaison',    S.comparaison
    'C5_synthese',       S.comparaisonSynthese
    'C5_tests',          S.comparaisonTests};
for i = 1:size(onglets, 1)
    writetable(ajouterMuscle(onglets{i, 2}, cfg), fx, 'Sheet', onglets{i, 1});
end
save(fullfile(cfg.outDir, sprintf('TPN1_resultats_%s.mat', cfg.groupe)), ...
    'cfg', 'I', 'chrono', 'A', 'R', 'RT', 'S', 'journal');

fid = fopen(fullfile(cfg.outDir, sprintf('TPN1_journal_%s.txt', cfg.groupe)), 'w', 'n', 'UTF-8');
fprintf(fid, 'TPN1 - journal de traitement - %s\n\n', string(datetime('now')));
fprintf(fid, '%s\n', journal{:});
fclose(fid);

if cfg.figures
    tpn_figures(A, S, cfg);
end
fprintf('\nTerminé. Résultats dans : %s\n', cfg.outDir);

% -------------------------------------------------------------------------
function T = ajouterMuscle(T, cfg)
% Ajoute la colonne 'muscle' (cfg.muscles) à côté de la colonne 'capteur'.
if ~ismember('capteur', T.Properties.VariableNames), return, end
[ok, loc] = ismember(T.capteur, cfg.capteurs);
m = repmat({''}, height(T), 1);
m(ok) = reshape(cfg.muscles(loc(ok)), [], 1);
T.muscle = m;
m(ok) = reshape(cfg.musclesComplets(loc(ok)), [], 1);
T.muscleNom = m;
T = movevars(T, {'muscle', 'muscleNom'}, 'After', 'capteur');
end
