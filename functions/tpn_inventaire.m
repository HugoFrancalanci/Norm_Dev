function [I, chrono, log] = tpn_inventaire(cfg)
% TPN_INVENTAIRE  Recense tous les essais, applique les règles de nettoyage
% et reconstitue la chronologie de la session à partir des en-têtes CSV.
%
% Étapes :
%  1. Parcours de dataRoot/P*/<dossier du bloc>/*.csv (fichiers verrou
%     '.~lock.*' ignorés).
%  2. Décodage du nom : <prefixe><tache>_<rep>[_<reprise>].csv
%  3. Lecture de l'en-tête (date/heure, durée, n° de série des capteurs).
%  4. Corrections d'étiquette explicites (cfg.corrections).
%  5. Détection des doublons (même date/heure + même durée chez un sujet).
%  6. Tâches hors liste, conflits (même tâche/rep deux fois), exclusions.
%
% Sorties :
%   I      : table, une ligne par fichier (colonne 'inclus' = utilisé)
%   chrono : table, une ligne par sujet x bloc x tâche (n essais, heures,
%            intervalle médian entre essais)
%   log    : cellstr des évènements de nettoyage (pour le rapport)

log = {};
sujets = cfg.sujets;
if isempty(sujets)
    d = dir(fullfile(cfg.dataRoot, 'P*'));
    sujets = sort({d([d.isdir]).name});
end

L = struct('sujet', {}, 'bloc', {}, 'fichier', {}, 'chemin', {}, ...
    'tacheFichier', {}, 'repFichier', {}, 'repriseFichier', {}, ...
    'tache', {}, 'rep', {}, 'dateHeure', {}, 'duree', {}, ...
    'statut', {}, 'note', {});

for s = 1:numel(sujets)
    for b = 1:numel(cfg.blocs)
        B = cfg.blocs(b);
        dossier = fullfile(cfg.dataRoot, sujets{s}, B.dossier);
        f = dir(fullfile(dossier, '*.csv'));
        f = f(~startsWith({f.name}, '.~lock'));
        if isempty(f)
            log{end+1} = sprintf('%s : aucun fichier dans %s', sujets{s}, B.dossier); %#ok<AGROW>
        end
        for i = 1:numel(f)
            e.sujet = sujets{s};
            e.bloc = B.id;
            e.fichier = f(i).name;
            e.chemin = fullfile(dossier, f(i).name);
            [~, nom] = fileparts(f(i).name);
            [e.tacheFichier, e.repFichier, e.repriseFichier, ok] = ...
                decoderNom(nom, B.prefixe);
            e.tache = e.tacheFichier;
            e.rep = e.repFichier;
            D = tpn_lire_delsys_csv(e.chemin, cfg.capteurs, true);
            e.dateHeure = D.dateHeure;
            e.duree = D.duree;
            e.statut = 'ok';
            e.note = '';
            if ~ok
                e.statut = 'nom_invalide';
                e.note = 'Nom de fichier non conforme';
            elseif e.repriseFichier > 0
                e.note = sprintf('Suffixe de reprise _%d', e.repriseFichier);
            end
            ecart = ~isnan(D.serie) & D.serie ~= cfg.capteurSerie;
            if any(ecart)
                msg = sprintf('%s/%s : n° de série inattendu pour %s', ...
                    e.sujet, e.fichier, strjoin(cfg.capteurLabels(ecart), ', '));
                warning('tpn:serie', '%s', msg);
                log{end+1} = msg; %#ok<AGROW>
            end
            if any(isnan(D.serie))
                log{end+1} = sprintf('%s/%s : capteur(s) absent(s) : %s', ...
                    e.sujet, e.fichier, strjoin(cfg.capteurLabels(isnan(D.serie)), ', ')); %#ok<AGROW>
            end
            L(end+1) = e; %#ok<AGROW>
        end
    end
end
I = struct2table(L(:));

% --- 4. Corrections explicites ---------------------------------------------
if cfg.appliquerCorrections
    for c = 1:size(cfg.corrections, 1)
        k = find(strcmp(I.sujet, cfg.corrections{c, 1}) & ...
            strcmp(I.bloc, cfg.corrections{c, 2}) & ...
            strcmp(I.fichier, cfg.corrections{c, 3}));
        if isempty(k)
            log{end+1} = sprintf('Correction non appliquée (fichier introuvable) : %s/%s/%s', ...
                cfg.corrections{c, 1:3}); %#ok<AGROW>
            continue
        end
        I.tache{k} = cfg.corrections{c, 4};
        I.rep(k) = cfg.corrections{c, 5};
        I.statut{k} = 'corrige';
        I.note{k} = sprintf('%s_%d -> %s_%d : %s', I.tacheFichier{k}, ...
            I.repFichier(k), I.tache{k}, I.rep(k), cfg.corrections{c, 6});
        log{end+1} = sprintf('%s/%s : %s', I.sujet{k}, I.fichier{k}, I.note{k}); %#ok<AGROW>
    end
end

% --- 5. Doublons -------------------------------------------------------------
if cfg.supprimerDoublons
    cle = strcat(I.sujet, '|', string(I.dateHeure, 'yyyyMMddHHmmss'), '|', ...
        string(round(I.duree * 1000)));
    [u, ~, g] = unique(cle);
    for i = 1:numel(u)
        k = find(g == i);
        if numel(k) < 2, continue, end
        dansListe = arrayfun(@(j) any(strcmp(I.tache{j}, ...
            cfg.blocs(strcmp({cfg.blocs.id}, I.bloc{j})).taches)), k);
        [~, ordre] = sortrows([-dansListe(:), I.rep(k)]);
        garde = k(ordre(1));
        for j = k(ordre(2:end))'
            I.statut{j} = 'doublon';
            I.note{j} = sprintf('Enregistrement identique à %s (même date/heure)', ...
                I.fichier{garde});
            log{end+1} = sprintf('%s/%s : doublon de %s -> exclu', ...
                I.sujet{j}, I.fichier{j}, I.fichier{garde}); %#ok<AGROW>
        end
    end
end

% --- 6. Tâches hors liste, conflits, exclusions manuelles -------------------
for j = 1:height(I)
    if ~any(strcmp(I.statut{j}, {'ok', 'corrige'})), continue, end
    B = cfg.blocs(strcmp({cfg.blocs.id}, I.bloc{j}));
    if ~any(strcmp(I.tache{j}, B.taches))
        I.statut{j} = 'hors_liste';
        I.note{j} = sprintf('Tâche "%s" absente de la liste du bloc %s', I.tache{j}, B.id);
        log{end+1} = sprintf('%s/%s : %s', I.sujet{j}, I.fichier{j}, I.note{j}); %#ok<AGROW>
    end
end
actif = ismember(I.statut, {'ok', 'corrige'});
cle = strcat(I.sujet, '|', I.bloc, '|', I.tache, '|', string(I.rep));
[u, ~, g] = unique(cle(actif));
idxActif = find(actif);
for i = 1:numel(u)
    k = idxActif(g == i);
    if numel(k) < 2, continue, end
    [~, o] = sort(I.dateHeure(k));
    for j = k(o(2:end))'
        I.statut{j} = 'conflit';
        I.note{j} = sprintf('Même tâche/répétition que %s (conservé : le premier enregistré)', ...
            I.fichier{k(o(1))});
        log{end+1} = sprintf('%s/%s : %s', I.sujet{j}, I.fichier{j}, I.note{j}); %#ok<AGROW>
    end
end
for c = 1:size(cfg.exclusions, 1)
    k = find(strcmp(I.sujet, cfg.exclusions{c, 1}) & strcmp(I.bloc, cfg.exclusions{c, 2}) ...
        & strcmp(I.fichier, cfg.exclusions{c, 3}));
    if ~isempty(k)
        I.statut{k} = 'exclu';
        I.note{k} = cfg.exclusions{c, 4};
        log{end+1} = sprintf('%s/%s : exclu manuellement (%s)', I.sujet{k}, I.fichier{k}, I.note{k}); %#ok<AGROW>
    end
end
I.inclus = ismember(I.statut, {'ok', 'corrige'});
I = sortrows(I, {'sujet', 'dateHeure', 'fichier'});

% --- Chronologie -------------------------------------------------------------
J = I(I.inclus, :);
[G, cs, cb, ct] = findgroups(J.sujet, J.bloc, J.tache);
chrono = table(cs, cb, ct, 'VariableNames', {'sujet', 'bloc', 'tache'});
chrono.nEssais   = splitapply(@numel, J.rep, G);
chrono.debut     = splitapply(@min, J.dateHeure, G);
chrono.fin       = splitapply(@max, J.dateHeure, G);
chrono.intervalleMedian_s = splitapply(@(t) median(seconds(diff(sort(t)))), J.dateHeure, G);
chrono.dureeEssai_s = splitapply(@median, J.duree, G);
chrono = sortrows(chrono, {'sujet', 'debut'});
chrono.rangDansSession = zeros(height(chrono), 1);
for s = unique(chrono.sujet)'
    k = strcmp(chrono.sujet, s);
    chrono.rangDansSession(k) = (1:nnz(k))';
end
end

% -------------------------------------------------------------------------
function [tache, rep, reprise, ok] = decoderNom(nom, prefixe)
tache = ''; rep = NaN; reprise = 0; ok = false;
if ~startsWith(nom, prefixe), return, end
reste = nom(numel(prefixe)+1:end);
t = regexp(reste, '^(.+?)_(\d+)(?:_(\d+))?$', 'tokens', 'once');
if isempty(t), return, end
tache = t{1};
rep = str2double(t{2});
if numel(t) > 2 && ~isempty(t{3}), reprise = str2double(t{3}); end
ok = true;
end
