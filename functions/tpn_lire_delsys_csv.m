function D = tpn_lire_delsys_csv(fichier, capteurs, enTeteSeul)
% TPN_LIRE_DELSYS_CSV  Lit un export CSV Delsys Trigno Discover (2.0.1.3).
%
% Format observé (séparateur ';', virgule décimale) :
%   L1  Application:; Trigno Discover (2.0.1.3)
%   L2  Date/Time:; 18/11/2026 14:07:34
%   L3  Collection Length (seconds):; 4,995
%   L4  EMG_6 (67215); ; EMG_2 (67163); ...      -> capteur (n° de série)
%   L5  sensor mode: 40; ; ...
%   L6  EMG 6 Time Series (s); EMG 6 (mV); ...   -> ordre des colonnes
%   L7  ; 2148,1481 Hz; ...
%   L8  ; 0,000465517... s; ... ; Type; Name; Label; ... (colonnes
%       d'évènements/métriques, vides dans toutes les données SAIN)
%   L9+ temps; valeur; temps; valeur; ... (8 paires) ; colonnes vides
%
% Les colonnes sont réordonnées par NUMÉRO DE CAPTEUR (EMG 1 -> colonne 1),
% car l'ordre d'export varie entre sujets.
%
% Sortie D :
%   .emg        [N x numel(capteurs)] en mV (NaN si capteur absent)
%   .fs         fréquence d'échantillonnage (Hz) = 1 / pas de temps
%   .dateHeure  datetime de l'enregistrement
%   .duree      durée annoncée (s)
%   .serie      n° de série par capteur (NaN si absent)
%   .ordreCol   numéros de capteur dans l'ordre des colonnes du fichier

if nargin < 3, enTeteSeul = false; end

fid = fopen(fichier, 'r', 'n', 'UTF-8');
if fid < 0, error('tpn:lecture', 'Impossible d''ouvrir %s', fichier); end
nettoyage = onCleanup(@() fclose(fid));
hdr = cell(8, 1);
for i = 1:8
    hdr{i} = fgetl(fid);
end
hdr{1} = regexprep(hdr{1}, '^\xFEFF', '');   % BOM éventuel

% --- En-tête ---------------------------------------------------------------
D.dateHeure = datetime(strtrim(extractAfter(hdr{2}, ';')), ...
    'InputFormat', 'dd/MM/yyyy HH:mm:ss');
D.duree = str2double(strrep(strtrim(extractAfter(hdr{3}, ';')), ',', '.'));

tokS = regexp(hdr{4}, 'EMG_(\d+) \((\d+)\)', 'tokens');
D.serie = nan(1, numel(capteurs));
for i = 1:numel(tokS)
    k = str2double(tokS{i}{1});
    j = find(capteurs == k, 1);
    if ~isempty(j), D.serie(j) = str2double(tokS{i}{2}); end
end

tokC = regexp(hdr{6}, 'EMG (\d+) \(mV\)', 'tokens');
D.ordreCol = cellfun(@(c) str2double(c{1}), tokC);
nPaires = numel(D.ordreCol);

dt = regexp(hdr{8}, '([\d,]+) s', 'tokens', 'once');
D.fs = 1 / str2double(strrep(dt{1}, ',', '.'));

if enTeteSeul
    D.emg = [];
    return
end

% --- Données ---------------------------------------------------------------
txt = fread(fid, '*char')';
txt = strrep(txt, ',', '.');
fmt = [repmat('%f', 1, 2 * nPaires) '%*[^\n]'];
C = textscan(txt, fmt, 'Delimiter', ';', 'CollectOutput', true, ...
    'EmptyValue', NaN, 'ReturnOnError', false);
M = C{1};
valeurs = M(:, 2:2:end);
valeurs = valeurs(~all(isnan(valeurs), 2), :);

D.emg = nan(size(valeurs, 1), numel(capteurs));
for c = 1:nPaires
    j = find(capteurs == D.ordreCol(c), 1);
    if ~isempty(j), D.emg(:, j) = valeurs(:, c); end
end
end
