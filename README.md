# TPN1 : comparaison des méthodes de normalisation EMG (groupe SAIN)

MATLAB R2026a, avec Signal Processing Toolbox et Statistics and Machine Learning Toolbox.
Le protocole d'acquisition (reconstitué depuis les données) et le protocole d'analyse sont détaillés en tête de `main_TPN1_normalisation.m`.

## Installation (une fois par poste)

1. Copier `config_local_exemple.m` en `config_local.m` (même dossier).
2. Dans `config_local.m`, indiquer le chemin de votre dossier de données `SAIN` (`cfg.dataRoot`).
3. Lancer `main_TPN1_normalisation.m`.

`config_local.m` n'est pas versionné : chacun garde son propre chemin. Les données brutes ne sont pas dans le dépôt.

## Fichiers

| Fichier | Rôle |
|---|---|
| `main_TPN1_normalisation.m` | Protocole + pipeline complet + export |
| `config_TPN1.m` | Blocs, méthodes, capteurs, traitement, nettoyage, stats (commun à tous) |
| `config_local_exemple.m` | Modèle des réglages propres à chaque poste (chemin des données) |
| `functions/tpn_inventaire.m` | Recensement des essais, corrections, doublons, chronologie |
| `functions/tpn_lire_delsys_csv.m` | Lecture des CSV Trigno Discover (colonnes par n° de capteur) |
| `functions/tpn_pretraitement.m` | Filtrage 20 à 450 Hz + RMS glissante |
| `functions/tpn_extraire_amplitudes.m` | Pic RMS / RMS d'essai / QC, avec cache |
| `functions/tpn_valeurs_reference.m` | Valeur de normalisation par méthode et par tâche |
| `functions/tpn_tache_muscle.m` | Tâche du protocole pour un muscle dans un bloc |
| `functions/tpn_analyses.m` | C1 amplitude, C2 fiabilité, C3 validité, C4 variabilité, C5 comparaison des méthodes |
| `functions/tpn_icc.m` | ICC(2,1) et ICC(3,1) avec IC 95 % |
| `functions/tpn_figures.m` | Figures F1 à F5 et QC par sujet |

## Sorties

Dans `results/` (non versionné, régénéré à chaque lancement) : classeur Excel (un onglet par tableau), `.mat`, journal des décisions de nettoyage, figures. Ces fichiers contiennent des valeurs par participant : ne pas les déposer sur le dépôt.

## Méthodes

Muscles (`cfg.muscles`) : EMG1 tenseur du fascia lata, EMG2 droit fémoral, EMG3 vaste latéral, EMG4 vaste médial, EMG5 biceps fémoral, EMG6 semi-tendineux, EMG7 gastrocnémien latéral, EMG8 gastrocnémien médial.

Méthodes (protocole de l'équipe) : B1 charge fixe absolue 5 kg (une position par muscle, `cfg.tacheMuscle`), B2 charge fixe relative (% du max de la jambe opposée), B3 vélo unilatéral, MVC en référence.
Encore à confirmer : pourcentage de la charge relative chez les sujets sains, positions des MVC.
