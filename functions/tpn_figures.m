function tpn_figures(A, S, cfg)
% TPN_FIGURES  Figures de synthèse (dossier results/figures) :
%  F1 : valeur de chaque méthode en %MVC, par capteur (points = sujets)
%  F2 : fiabilité intra-session (ICC(2,1)) méthode x capteur
%  F3 : chaque méthode vs MVC (log-log), par capteur
%  F4 : variabilité inter-sujets (CV) de la tâche cible selon la normalisation
% Figures QC (results/figures/QC) : pic RMS de chaque essai x capteur.

dFig = fullfile(cfg.outDir, 'figures');
if ~exist(dFig, 'dir'), mkdir(dFig); end
nC = numel(cfg.capteurs);
labC = etiquettesCapteurs(cfg);
mIds = {cfg.methodes.id};
mLib = {cfg.methodes.libelle};
coul = lines(numel(mIds));
refId = S.methodeReference;
% Méthodes montrées (cfg.methodesFigures), les autres restent dans l'Excel
sel = mIds;
if isfield(cfg, 'methodesFigures') && ~isempty(cfg.methodesFigures)
    sel = cfg.methodesFigures(ismember(cfg.methodesFigures, mIds));
end
autres = setdiff(sel, refId, 'stable');

%% F1 ---------------------------------------------------------------------------
f = nouvelleFigure([50 50 1500 800]);
tl = tiledlayout(f, 2, ceil(nC / 2), 'TileSpacing', 'compact');
for k = 1:nC
    ax = nexttile(tl); hold(ax, 'on');
    for m = 1:numel(autres)
        x = S.pctMVC.pctMVC(strcmp(S.pctMVC.methode, autres{m}) & ...
            S.pctMVC.capteur == cfg.capteurs(k));
        x = x(~isnan(x));
        if isempty(x), continue, end
        boxchart(ax, m * ones(size(x)), x, 'BoxFaceColor', coul(strcmp(mIds, autres{m}), :), ...
            'MarkerStyle', 'none');
        scatter(ax, m + 0.15 * (rand(size(x)) - 0.5), x, 18, 'k', 'filled', ...
            'MarkerFaceAlpha', 0.6);
    end
    yline(ax, 100, '--', 'MVC', 'Color', [0.4 0.4 0.4]);
    set(ax, 'XTick', 1:numel(autres), 'XTickLabel', autres, 'YScale', 'log', ...
        'TickLabelInterpreter', 'none');
    title(ax, labC{k}, 'Interpreter', 'none');
    if mod(k - 1, ceil(nC / 2)) == 0, ylabel(ax, '% de la référence MVC (log)'); end
    grid(ax, 'on');
end
title(tl, 'C1 : Valeur de référence de chaque méthode exprimée en % de la MVC');
sauver(f, fullfile(dFig, 'F1_magnitude_pctMVC'), cfg);

%% F2 ---------------------------------------------------------------------------
F = S.fiabiliteMethodes;
M = nan(numel(sel), nC);
for i = 1:height(F)
    M(strcmp(sel, F.methode{i}), cfg.capteurs == F.capteur(i)) = F.ICC21(i);
end
libSel = mLib(cellfun(@(id) find(strcmp(mIds, id)), sel));
f = nouvelleFigure([50 50 1000 450]);
h = heatmap(f, labC, libSel, round(M, 2), 'ColorLimits', [0 1], ...
    'Colormap', parula(256), 'MissingDataLabel', 'n<3');
h.Title = 'C2 : Fiabilité intra-session des méthodes : ICC(2,1) entre répétitions';
h.XLabel = 'Capteur'; h.YLabel = 'Méthode';
sansTeX(h);
sauver(f, fullfile(dFig, 'F2_fiabilite_ICC_methodes'), cfg);

F = S.fiabiliteTaches;
lig = strcat(F.bloc, ':', F.tache, {' '}, strrep(strrep(F.mesure, '_uV', ''), 'rmsEssai', 'rms'));
[u, ~, g] = unique(lig, 'stable');
M = nan(numel(u), nC);
for i = 1:height(F)
    M(g(i), cfg.capteurs == F.capteur(i)) = F.ICC21(i);
end
f = nouvelleFigure([50 50 1000 120 + 28 * numel(u)]);
h = heatmap(f, labC, u, round(M, 2), 'ColorLimits', [0 1], ...
    'Colormap', parula(256), 'MissingDataLabel', 'n<3');
h.Title = 'C2 : Fiabilité par tâche : ICC(2,1) entre répétitions';
sansTeX(h);
sauver(f, fullfile(dFig, 'F2b_fiabilite_ICC_taches'), cfg);

%% F3 ---------------------------------------------------------------------------
P = S.pctMVC;
f = nouvelleFigure([50 50 1500 800]);
tl = tiledlayout(f, 2, ceil(nC / 2), 'TileSpacing', 'compact');
for k = 1:nC
    ax = nexttile(tl); hold(ax, 'on');
    r = P(strcmp(P.methode, refId) & P.capteur == cfg.capteurs(k), :);
    for m = 1:numel(autres)
        a = P(strcmp(P.methode, autres{m}) & P.capteur == cfg.capteurs(k), :);
        [tf, loc] = ismember(a.sujet, r.sujet);
        scatter(ax, r.valeur_uV(loc(tf)), a.valeur_uV(tf), 30, ...
            coul(strcmp(mIds, autres{m}), :), 'filled', 'DisplayName', autres{m});
    end
    v = P.valeur_uV(P.capteur == cfg.capteurs(k) & P.valeur_uV > 0);
    lim = [min(v) / 1.3, max(v) * 1.3];
    plot(ax, lim, lim, 'k--', 'HandleVisibility', 'off');
    set(ax, 'XScale', 'log', 'YScale', 'log', 'TickLabelInterpreter', 'none', ...
        'XLim', lim, 'YLim', lim);
    axis(ax, 'square');
    xlabel(ax, 'MVC (µV)'); ylabel(ax, 'Méthode (µV)');
    title(ax, labC{k}, 'Interpreter', 'none'); grid(ax, 'on');
    if k == 1, legend(ax, 'Location', 'northwest', 'Interpreter', 'none'); end
end
title(tl, 'C3 : Valeur de chaque méthode vs MVC (chaque point = un sujet)');
sauver(f, fullfile(dFig, 'F3_methodes_vs_MVC'), cfg);

%% F4 ---------------------------------------------------------------------------
Vt = S.variabilite;
noms = unique(Vt.normalisation, 'stable');
noms = noms(ismember(noms, [{'brut_uV'}, sel]));   % méthodes montrées seulement
M = nan(nC, numel(noms));
for i = 1:height(Vt)
    j = strcmp(noms, Vt.normalisation{i});
    if any(j), M(cfg.capteurs == Vt.capteur(i), j) = Vt.CV_pct(i); end
end
f = nouvelleFigure([50 50 1100 450]);
ax = axes(f);
bar(ax, M);
set(ax, 'XTickLabel', labC, 'TickLabelInterpreter', 'none', 'XTickLabelRotation', 25);
ylabel(ax, 'CV inter-sujets (%)');
legend(ax, noms, 'Interpreter', 'none', 'Location', 'eastoutside');
title(ax, sprintf('C4 : Variabilité inter-sujets de %s:%s (%s) selon la normalisation', ...
    cfg.tacheCible.bloc, cfg.tacheCible.tache, cfg.tacheCible.valeur), 'Interpreter', 'none');
grid(ax, 'on');
sauver(f, fullfile(dFig, 'F4_variabilite_tache_cible'), cfg);

%% F5 : comparaison des méthodes alternatives entre elles -------------------------
if isfield(S, 'comparaison')
    T = S.comparaison;
    comp = cfg.methodesComparees;
    crit = {'ICC21', 'CVintra_pct', 'rhoMVC', 'CV_pctMVC'};
    tit = {'Fiabilité : ICC(2,1) (haut = mieux)', 'CV intra-sujet, % (bas = mieux)', ...
        'Classement vs MVC : Spearman (haut = mieux)', 'Dispersion du %MVC entre sujets, % (bas = mieux)'};
    libC = cellfun(@(id) cfg.methodes(strcmp({cfg.methodes.id}, id)).libelle, comp, 'uni', 0);
    cc = [0.85 0.37 0.01; 0.49 0.18 0.56; 0.47 0.67 0.19];
    f = nouvelleFigure([50 50 1700 900]);
    tl = tiledlayout(f, 2, 2, 'TileSpacing', 'compact');
    for q = 1:numel(crit)
        ax = nexttile(tl);
        M = nan(nC, numel(comp));
        for i = 1:height(T)
            M(cfg.capteurs == T.capteur(i), strcmp(comp, T.methode{i})) = T.(crit{q})(i);
        end
        b = bar(ax, M);
        for j = 1:numel(b), b(j).FaceColor = cc(1 + mod(j - 1, 3), :); end
        set(ax, 'XTickLabel', labC, 'TickLabelInterpreter', 'none', 'XTickLabelRotation', 25);
        title(ax, tit{q}); grid(ax, 'on');
        if q == 1
            lg = legend(ax, libC, 'Orientation', 'horizontal', 'Interpreter', 'none');
            lg.Layout.Tile = 'south';
        end
    end
    title(tl, 'C5 : comparaison des méthodes alternatives entre elles (MVC = étalon)');
    sauver(f, fullfile(dFig, 'F5_comparaison_methodes'), cfg);
end

%% QC par sujet -------------------------------------------------------------------
if ~cfg.figuresQC, return, end
dQC = fullfile(dFig, 'QC');
if ~exist(dQC, 'dir'), mkdir(dQC); end
for s = unique(A.sujet)'
    a = A(strcmp(A.sujet, s{1}), :);
    [u, ~, g] = unique(strcat(a.bloc, ':', a.tache, '_', string(a.rep)), 'stable');
    M = nan(numel(u), nC);
    Q = false(numel(u), nC);
    for i = 1:height(a)
        M(g(i), cfg.capteurs == a.capteur(i)) = a.pic_uV(i);
        Q(g(i), cfg.capteurs == a.capteur(i)) = a.qcSNR(i) | a.sature(i);
    end
    f = nouvelleFigure([50 50 900 120 + 18 * numel(u)]);
    h = heatmap(f, labC, cellstr(u), round(M), 'Colormap', turbo(256), ...
        'ColorScaling', 'scaledcolumns');
    h.Title = sprintf('%s : pic RMS (µV) par essai, échelle par capteur ; signalés QC : %d', ...
        s{1}, nnz(Q));
    h.FontSize = 8;
    sansTeX(h);
    sauver(f, fullfile(dQC, sprintf('QC_%s', s{1})), cfg);
end
end

% -------------------------------------------------------------------------
function lab = etiquettesCapteurs(cfg)
% Nom complet du muscle si renseigné (cfg.musclesComplets), sinon EMGk
lab = cfg.capteurLabels;
noms = {};
if isfield(cfg, 'musclesComplets'), noms = cfg.musclesComplets; end
for k = 1:numel(lab)
    if numel(noms) >= k && ~isempty(noms{k})
        lab{k} = sprintf('%s (%s)', noms{k}, lab{k});
    elseif ~isempty(cfg.muscles{k})
        lab{k} = sprintf('%s (%s)', lab{k}, cfg.muscles{k});
    end
end
end

function f = nouvelleFigure(position)
% Figure invisible, thème clair forcé (le thème sombre de MATLAB serait
% sinon repris à l'export).
f = figure('Visible', 'off', 'Position', position, 'Color', 'w');
if isprop(f, 'Theme'), f.Theme = 'light'; end
end

function sansTeX(h)
% Évite que les '_' des noms (B3_pic, flex_RE) soient lus comme indices.
if isprop(h, 'Interpreter'), h.Interpreter = 'none'; end
end

function sauver(f, chemin, cfg)
exportgraphics(f, [chemin '.' cfg.formatFig], 'Resolution', 200);
close(f);
end
