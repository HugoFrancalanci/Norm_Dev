function cfg = config_TPN1()
% CONFIG_TPN1  Paramètres de l'analyse TPN1 - Comparaison des méthodes de
% normalisation EMG (groupe SAIN).
%
% Tout ce qui est modifiable se trouve ici : chemins, définition des blocs,
% capteurs, traitement du signal, règles de nettoyage des données et
% paramètres statistiques. Le protocole complet est décrit dans
% main_TPN1_normalisation.m.

%% ------------------------------------------------------------------------
%  1. Chemins
%  ------------------------------------------------------------------------
% Le chemin des données est propre à chaque poste : il est défini dans
% config_local.m (non versionné, appliqué à la fin de ce fichier). Pour
% l'installer : copier config_local_exemple.m en config_local.m et y
% indiquer le chemin de son dossier SAIN.
cfg.dataRoot  = '';
cfg.projetDir = fileparts(mfilename('fullpath'));
cfg.outDir    = fullfile(cfg.projetDir, 'results');
cfg.groupe    = 'SAIN';

% Sujets à analyser : {} = tous les dossiers 'P*' de dataRoot.
% Le dossier '_sauvegarde_originaux' (fichiers bruts avant renommage) est
% ignoré automatiquement.
cfg.sujets = {};

%% ------------------------------------------------------------------------
%  2. Blocs d'enregistrement (= dossiers de chaque sujet)
%  ------------------------------------------------------------------------
% Nommage des fichiers : <prefixe><tache>_<repetition>.csv
%   ex. 1flex_RE_2.csv -> bloc B1, tâche 'flex_RE', répétition 2
%       MVCank_3.csv   -> bloc MVC, tâche 'ank', répétition 3
%       velo_1.csv     -> bloc B3,  tâche 'velo', répétition 1
%
% 'type' définit uniquement la façon de résumer l'amplitude de référence :
%   'tache_isolee' : valeur = pic de RMS glissante (max sur les essais)
%   'cyclique'     : tâche répétitive (pédalage) -> pic ET moyenne de la
%                    tâche (méthodes PeakTask / MeanTask, Burden 2010)
%
% 'description' : méthode de normalisation du bloc, d'après le protocole
% de l'équipe (document « Méthodes de normalisation à étudier », 26/11/2026).
%
% Protocole membre inférieur (bloc 1) : poids de cheville de 5 kg, position
% maintenue 3 à 5 s, une position par muscle :
%   TFL     décubitus latéral, hanche neutre, jambe à 45° d'abduction  -> 1abd
%   RF      assis, hanche à 90°, genou à 60°                           -> 1ext
%   VM/VL   assis, hanche à 90°, genou au plus près de l'extension     -> 1ext_tot
%   ST      debout, hanche neutre, genou fléchi à 90°                  -> 1flex
%   BF      idem, genou fléchi à 90° en rotation externe               -> 1flex_RE
%   GM/GL   décubitus ventral, genou à 30°, poids sur l'avant-pied     -> 1ank
b = struct('id', {}, 'dossier', {}, 'prefixe', {}, 'taches', {}, ...
    'type', {}, 'description', {});
b(end+1) = struct('id', 'B1', 'dossier', 'V1_emg_norm_1', 'prefixe', '1', ...
    'taches', {{'flex', 'flex_RE', 'ext', 'ext_tot', 'abd', 'ank'}}, ...
    'type', 'tache_isolee', ...
    'description', 'Charge fixe absolue : poids de cheville 5 kg, position maintenue 3 à 5 s');
% Bloc 2 : charge fixe relative, en % de la force max du membre opposé
% (« on prend le max de la jambe opposée ») ; 25 % lors du test sur le
% premier patient, valeur exacte à confirmer pour le groupe SAIN.
b(end+1) = struct('id', 'B2', 'dossier', 'V1_emg_norm_2', 'prefixe', '2', ...
    'taches', {{'ext', 'ank', 'abd', 'flex'}}, ...
    'type', 'tache_isolee', ...
    'description', 'Charge fixe relative : % de la force max de la jambe opposée');
b(end+1) = struct('id', 'B3', 'dossier', 'V1_emg_norm_3', 'prefixe', '', ...
    'taches', {{'velo'}}, ...
    'type', 'cyclique', ...
    'description', 'Fonctionnelle : vélo unilatéral');
b(end+1) = struct('id', 'MVC', 'dossier', 'V1_emg_norm_MVC', 'prefixe', 'MVC', ...
    'taches', {{'ext', 'ank', 'abd', 'flex'}}, ...
    'type', 'tache_isolee', ...
    'description', 'Contractions maximales (V1_emg_norm_MVC) : référence');
cfg.blocs = b;
cfg.blocReference = 'MVC';   % bloc servant de référence (dénominateur %MVC)

%% ------------------------------------------------------------------------
%  3. Méthodes de normalisation comparées
%  ------------------------------------------------------------------------
% Chaque méthode = une valeur de référence par sujet et par capteur.
%   bloc   : bloc source
%   valeur : 'batterie' -> max, sur toutes les tâches et répétitions du bloc,
%                          du pic de RMS glissante (approche "batterie de
%                          tests", Halaki & Ginn 2012)
%            'pic'      -> moyenne sur les essais du pic de RMS glissante
%                          (PeakTask, Burden 2010)
%            'moyenne'  -> moyenne sur les essais de la RMS de l'essai entier
%                          (MeanTask, Burden 2010)
%            'tache'    -> max sur les répétitions de la tâche du PROTOCOLE
%                          pour ce muscle (cfg.tacheMuscle), dans ce bloc
%
% Méthodes principales : B1 et B2 utilisent la tâche prévue par le protocole
% pour chaque muscle. Les variantes « batterie » (max sur toutes les tâches
% du bloc) et la MVC de la tâche du muscle sont gardées en sensibilité.
m = struct('id', {}, 'bloc', {}, 'valeur', {}, 'libelle', {});
m(end+1) = struct('id', 'MVC',    'bloc', 'MVC', 'valeur', 'batterie', 'libelle', 'MVC (batterie, référence)');
m(end+1) = struct('id', 'B1',     'bloc', 'B1',  'valeur', 'tache',    'libelle', 'Charge absolue 5 kg (B1)');
m(end+1) = struct('id', 'B2',     'bloc', 'B2',  'valeur', 'tache',    'libelle', 'Charge relative (B2)');
m(end+1) = struct('id', 'B3_pic', 'bloc', 'B3',  'valeur', 'pic',      'libelle', 'Vélo unilatéral, pic (B3)');
m(end+1) = struct('id', 'B3_moy', 'bloc', 'B3',  'valeur', 'moyenne',  'libelle', 'Vélo unilatéral, moyenne (B3)');
m(end+1) = struct('id', 'MVC_t',  'bloc', 'MVC', 'valeur', 'tache',    'libelle', 'MVC (tâche du muscle)');
m(end+1) = struct('id', 'B1_bat', 'bloc', 'B1',  'valeur', 'batterie', 'libelle', 'B1 (batterie, sensibilité)');
m(end+1) = struct('id', 'B2_bat', 'bloc', 'B2',  'valeur', 'batterie', 'libelle', 'B2 (batterie, sensibilité)');
cfg.methodes = m;
% Méthodes montrées dans les figures F1 à F3 (les autres restent dans l'Excel)
cfg.methodesFigures = {'MVC', 'B1', 'B2', 'B3_pic', 'B3_moy'};

% Tâche de chaque muscle, par bloc (même ordre que cfg.capteurs :
% TFL, RF, VL, VM, BF, ST, GL, GM), d'après le protocole.
cfg.tacheMuscle.B1  = {'abd', 'ext', 'ext_tot', 'ext_tot', 'flex_RE', 'flex', 'ank', 'ank'};
cfg.tacheMuscle.B2  = {'abd', 'ext', 'ext', 'ext', 'flex', 'flex', 'ank', 'ank'};
cfg.tacheMuscle.MVC = {'abd', 'ext', 'ext', 'ext', 'flex', 'flex', 'ank', 'ank'};

% C5 : comparaison des méthodes alternatives ENTRE ELLES (la MVC sert
% d'étalon). Question de l'expérimentateur : la charge relative (bloc 2,
% max de la jambe opposée) est-elle meilleure que les deux autres ?
cfg.methodesComparees = {'B1', 'B2', 'B3_pic'};
cfg.methodeTestee     = 'B2';

% Tâche cible pour le critère de variabilité inter-individuelle :
% amplitude moyenne (RMS de l'essai) de cette tâche, normalisée par chaque
% méthode, puis dispersion entre sujets.
cfg.tacheCible = struct('bloc', 'B3', 'tache', 'velo', 'valeur', 'moyenne');

%% ------------------------------------------------------------------------
%  4. Capteurs
%  ------------------------------------------------------------------------
% Identification par le NUMÉRO de capteur Delsys (EMG_1 ... EMG_8), jamais
% par la position de la colonne : l'ordre des colonnes varie entre sujets
% (ex. EMG_3/EMG_7 permutés chez P02, P05, P06).
cfg.capteurs = 1:8;
cfg.capteurLabels = arrayfun(@(k) sprintf('EMG%d', k), cfg.capteurs, 'uni', 0);
% Numéros de série attendus (lus dans l'en-tête des CSV, identiques chez
% tous les sujets SAIN). Un écart déclenche un avertissement.
cfg.capteurSerie = [67302 67163 67205 66223 67105 67215 66965 71256];
% Muscle de chaque capteur (non présent dans les données ; fourni par
% l'équipe le 26/11/2026). Utilisé dans les tableaux exportés et les figures.
%   EMG1 TFL : tenseur du fascia lata
%   EMG2 RF  : droit fémoral (rectus femoris)
%   EMG3 VL  : vaste latéral
%   EMG4 VM  : vaste médial
%   EMG5 BF  : biceps fémoral
%   EMG6 ST  : semi-tendineux
%   EMG7 GL  : gastrocnémien latéral
%   EMG8 GM  : gastrocnémien médial
cfg.muscles = {'TFL', 'RF', 'VL', 'VM', 'BF', 'ST', 'GL', 'GM'};
% Noms complets (figures et tableaux exportés)
cfg.musclesComplets = {'Tenseur du fascia lata', 'Droit fémoral', ...
    'Vaste latéral', 'Vaste médial', 'Biceps fémoral', 'Semi-tendineux', ...
    'Gastrocnémien latéral', 'Gastrocnémien médial'};

%% ------------------------------------------------------------------------
%  5. Traitement du signal (identique pour TOUS les blocs - Halaki & Ginn,
%     étape 5 ; Besomi 2020 : la normalisation n'est valide que si tâche de
%     référence et tâche d'intérêt sont traitées de la même façon)
%  ------------------------------------------------------------------------
cfg.sig.retirerMoyenne  = true;     % retrait de l'offset DC
cfg.sig.passeBande      = [20 450]; % Hz (bande passante Trigno : 20-450 Hz)
cfg.sig.ordreFiltre     = 4;        % ordre du Butterworth passe-bande
                                    % (appliqué avec filtfilt -> phase nulle)
cfg.sig.notch50         = false;    % filtre coupe-bande 50 Hz (désactivé :
                                    % non recommandé sans preuve de parasite)
cfg.sig.rogneBords      = 0.10;     % s retirées au début et à la fin
                                    % (transitoires de filtrage)
cfg.sig.fenetreRMS      = 0.250;    % s, fenêtre de RMS glissante (centrée)
cfg.sig.plageCapteur    = 5.5;      % mV, plage d'entrée Trigno (projet Delsys)
cfg.sig.seuilSaturation = 0.99;     % fraction de la plage -> saturation
cfg.sig.prctileBruit    = 5;        % percentile de la RMS glissante utilisé
                                    % comme niveau de repos d'un essai

%% ------------------------------------------------------------------------
%  6. Nettoyage des données
%  ------------------------------------------------------------------------
% 6a. Doublons : deux fichiers d'un même sujet ayant la même date/heure
% d'enregistrement (en-tête) et la même durée sont le même enregistrement
% (vérifié : fichiers identiques octet par octet, ex. P07). On conserve
% celui dont la tâche figure dans la liste du bloc, puis la plus petite
% répétition. Détection automatique.
cfg.supprimerDoublons = true;

% 6b. Corrections d'étiquette explicites (appliquées avant toute analyse,
% les fichiers source ne sont jamais modifiés). Chaque ligne doit être
% justifiée.
%
% P05, bloc B1 : aucun fichier '1flex' alors que 6 fichiers '1ext'.
%  - Chronologie (en-têtes) : 1ext_1..3 (14:13:48-14:14:20) sont enregistrés
%    AVANT 1flex_RE (14:15), c.-à-d. à la place occupée par 1flex chez
%    tous les autres sujets (ordre flex -> flex_RE -> ext -> ext_tot ->
%    abd -> ank) ; 1ext_1_2..3_2 (14:16:43-14:17:17) sont à la place de 1ext.
%  - Profil EMG : 1ext_1..3 activent EMG5/EMG6 comme 1flex des 7 autres
%    sujets ; 1ext_*_2 activent EMG1-EMG4 comme 1ext.
%  - Le journal de renommage de P05 est vide (pas de trace contraire).
%  - Confirmé dans son principe par l'expérimentateur (26/11/2026) : ordre
%    d'exécution correct mais noms inversés, comme pour P07 ; vérification
%    finale prévue sur l'ordinateur d'acquisition.
% Mettre cfg.appliquerCorrections = false pour analyser sans ces corrections.
cfg.appliquerCorrections = true;
cfg.corrections = { ...
 % sujet  bloc  fichier          tache   rep  justification
   'P05', 'B1', '1ext_1.csv',    'flex', 1,  'Position chronologique et profil EMG de 1flex (cf. config)'; ...
   'P05', 'B1', '1ext_2.csv',    'flex', 2,  'Position chronologique et profil EMG de 1flex (cf. config)'; ...
   'P05', 'B1', '1ext_3.csv',    'flex', 3,  'Position chronologique et profil EMG de 1flex (cf. config)'; ...
   'P05', 'B1', '1ext_1_2.csv',  'ext',  1,  'Reprise de 1ext (suffixe _2)'; ...
   'P05', 'B1', '1ext_2_2.csv',  'ext',  2,  'Reprise de 1ext (suffixe _2)'; ...
   'P05', 'B1', '1ext_3_2.csv',  'ext',  3,  'Reprise de 1ext (suffixe _2)'};

% 6c. Exclusions manuelles éventuelles (après inspection des figures QC) :
% {sujet, bloc, fichier, raison}
cfg.exclusions = cell(0, 4);

% 6d. Contrôle qualité (informatif par défaut) : rapport signal/bruit d'un
% essai = pic RMS / niveau de repos le plus bas du capteur dans la session.
cfg.qc.snrMin        = 3;      % seuil de signalement
cfg.qc.exclureSNR    = false;  % true = exclure les essais sous le seuil
cfg.qc.exclureSature = false;  % true = exclure les essais saturés

%% ------------------------------------------------------------------------
%  7. Statistiques
%  ------------------------------------------------------------------------
cfg.stats.alpha      = 0.05;
cfg.stats.nRepICC    = 3;   % nb de répétitions utilisées pour l'ICC
                            % (les 3 premières disponibles)

%% ------------------------------------------------------------------------
%  8. Divers
%  ------------------------------------------------------------------------
cfg.utiliserCache = true;   % réutiliser les amplitudes déjà extraites si
                            % les paramètres de traitement n'ont pas changé
cfg.figures       = true;
cfg.figuresQC     = true;   % une figure de contrôle par sujet
cfg.formatFig     = 'png';

%% ------------------------------------------------------------------------
%  9. Réglages locaux (config_local.m, non versionné)
%  ------------------------------------------------------------------------
% Appliqués en dernier : ils peuvent remplacer n'importe quel paramètre
% ci-dessus (au minimum cfg.dataRoot).
if isfile(fullfile(cfg.projetDir, 'config_local.m'))
    cfg = config_local(cfg);
end
if isempty(cfg.dataRoot) || ~isfolder(cfg.dataRoot)
    error('tpn:dataRoot', ['Dossier de données introuvable : "%s".\n' ...
        'Copiez config_local_exemple.m en config_local.m et indiquez-y ' ...
        'le chemin de votre dossier SAIN (cfg.dataRoot).'], cfg.dataRoot);
end
end
