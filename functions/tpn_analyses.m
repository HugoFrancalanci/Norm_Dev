function S = tpn_analyses(A, R, RT, cfg)
% TPN_ANALYSES  Comparaison des méthodes de normalisation selon les critères
% de Burden (2010) et du projet (fiabilité, validité convergente) :
%
%  C1. Magnitude      : valeur de chaque méthode en % de la référence MVC ;
%                       Friedman + Wilcoxon appariés (Holm) ; tâche qui
%                       produit le maximum (Halaki & Ginn 2012).
%  C2. Fiabilité      : intra-session entre répétitions, ICC(2,1), ICC(3,1),
%                       SEM, CV intra-sujet ; par tâche et par méthode.
%  C3. Validité conv. : Spearman entre méthodes (classement des sujets) et
%                       accord en ratio (Bland-Altman sur log10).
%  C4. Variabilité    : dispersion inter-sujets (CV, QCD) de la tâche cible
%                       normalisée par chaque méthode vs EMG brute.
%  C5. Comparaison    : méthodes alternatives entre elles (fiabilité, CV
%                       intra-sujet, classement et stabilité du %MVC) et
%                       test de cfg.methodeTestee contre les autres.

alpha = cfg.stats.alpha;
ref = cfg.blocReference;
mIds = {cfg.methodes.id};
refId = mIds{strcmp({cfg.methodes.bloc}, ref) & strcmp({cfg.methodes.valeur}, 'batterie')};
autres = setdiff(mIds, refId, 'stable');
nC = numel(cfg.capteurs);
sujets = unique(R.sujet);

% Matrice V(sujet, méthode, capteur)
V = nan(numel(sujets), numel(mIds), nC);
for i = 1:height(R)
    V(strcmp(sujets, R.sujet{i}), strcmp(mIds, R.methode{i}), ...
        cfg.capteurs == R.capteur(i)) = R.valeur_uV(i);
end
iRef = strcmp(mIds, refId);

%% C1. Magnitude ---------------------------------------------------------------
P = R;
P.pctMVC = nan(height(P), 1);
for i = 1:height(P)
    vr = V(strcmp(sujets, P.sujet{i}), iRef, cfg.capteurs == P.capteur(i));
    P.pctMVC(i) = 100 * P.valeur_uV(i) / vr;
end
S.pctMVC = P;

c = {};
for m = 1:numel(mIds)
    for k = 1:nC
        x = 100 * V(:, m, k) ./ V(:, iRef, k);
        ok = ~isnan(x);
        p = NaN;
        if m ~= find(iRef) && nnz(ok) >= 5
            p = signrank(V(ok, m, k), V(ok, iRef, k));
        end
        c(end+1, :) = {mIds{m}, cfg.capteurs(k), nnz(ok), median(x, 'omitnan'), ...
            prctile(x(ok), 25), prctile(x(ok), 75), min(x), max(x), ...
            mean(x, 'omitnan'), std(x, 'omitnan'), nnz(x > 100), p}; %#ok<AGROW>
    end
end
S.magnitude = cell2table(c, 'VariableNames', {'methode', 'capteur', 'n', ...
    'mediane_pctMVC', 'q1', 'q3', 'min', 'max', 'moyenne', 'sd', ...
    'nSup100', 'p_Wilcoxon_vs_MVC'});
S.magnitude.p_Holm = holm(S.magnitude.p_Wilcoxon_vs_MVC, S.magnitude.capteur);

% Friedman (méthodes autres que la référence, cas complets) + post-hoc
iA = find(~iRef);
cF = {}; cW = {};
for k = 1:nC
    X = 100 * V(:, iA, k) ./ V(:, iRef, k);
    X = X(all(~isnan(X), 2), :);
    if size(X, 1) >= 3
        [pF, tb] = friedman(X, 1, 'off');
        cF(end+1, :) = {cfg.capteurs(k), size(X, 1), tb{2, 5}, pF}; %#ok<AGROW>
        paires = nchoosek(1:numel(iA), 2);
        pw = nan(size(paires, 1), 1);
        for q = 1:size(paires, 1)
            pw(q) = signrank(X(:, paires(q, 1)), X(:, paires(q, 2)));
        end
        pH = holm(pw, ones(size(pw)));
        for q = 1:size(paires, 1)
            cW(end+1, :) = {cfg.capteurs(k), mIds{iA(paires(q, 1))}, ...
                mIds{iA(paires(q, 2))}, size(X, 1), ...
                median(X(:, paires(q, 1)) - X(:, paires(q, 2))), pw(q), pH(q)}; %#ok<AGROW>
        end
    end
end
S.friedman = cell2table(cF, 'VariableNames', {'capteur', 'n', 'chi2', 'p'});
S.posthoc = cell2table(cW, 'VariableNames', {'capteur', 'methodeA', 'methodeB', ...
    'n', 'diffMediane_pctMVC', 'p', 'p_Holm'});

% Ratio tâche par tâche (même nom de tâche dans un bloc et dans le bloc MVC)
tMVC = RT(strcmp(RT.bloc, ref), :);
T = RT(~strcmp(RT.bloc, ref), :);
[tf, loc] = ismember(strcat(T.sujet, '|', T.tache, '|', string(T.capteur)), ...
    strcat(tMVC.sujet, '|', tMVC.tache, '|', string(tMVC.capteur)));
T = T(tf, :);
T.maxMVC_uV = tMVC.max_uV(loc(tf));
T.pctMVC_meme_tache = 100 * T.max_uV ./ T.maxMVC_uV;
S.tacheParTache = T;
[G, gb, gt, gc] = findgroups(T.bloc, T.tache, T.capteur);
S.tacheParTacheResume = table(gb, gt, gc, splitapply(@numel, T.pctMVC_meme_tache, G), ...
    splitapply(@median, T.pctMVC_meme_tache, G), ...
    splitapply(@(x) prctile(x, 25), T.pctMVC_meme_tache, G), ...
    splitapply(@(x) prctile(x, 75), T.pctMVC_meme_tache, G), ...
    'VariableNames', {'bloc', 'tache', 'capteur', 'n', 'mediane_pctMVC', 'q1', 'q3'});

% Origine du maximum : quelle tâche produit le max par capteur
%  (a) dans le bloc MVC ; (b) toutes tâches de tous les blocs confondues
RT.blocTache = strcat(RT.bloc, ':', RT.tache);
c = {};
for portee = ["MVC", "tous"]
    if portee == "MVC", X = RT(strcmp(RT.bloc, ref), :); else, X = RT; end
    [G, gs, gc] = findgroups(X.sujet, X.capteur);
    for g = 1:max(G)
        x = X(G == g, :);
        [~, j] = max(x.max_uV);
        c(end+1, :) = {char(portee), gs{g}, gc(g), x.blocTache{j}, x.max_uV(j)}; %#ok<AGROW>
    end
end
O = cell2table(c, 'VariableNames', {'portee', 'sujet', 'capteur', 'tacheMax', 'max_uV'});
S.origineMax = O;
[G, gp, gc, gt] = findgroups(O.portee, O.capteur, O.tacheMax);
S.origineMaxResume = table(gp, gc, gt, splitapply(@numel, O.sujet, G), ...
    'VariableNames', {'portee', 'capteur', 'tacheMax', 'nSujets'});

%% C2. Fiabilité intra-session ------------------------------------------------
nR = cfg.stats.nRepICC;
Ai = A(A.qcInclus, :);
% (a) par tâche
c = {};
blocs = unique(RT.bloc, 'stable');
for b = 1:numel(blocs)
    taches = unique(RT.tache(strcmp(RT.bloc, blocs{b})), 'stable');
    for t = 1:numel(taches)
        sel = strcmp(Ai.bloc, blocs{b}) & strcmp(Ai.tache, taches{t});
        mesures = {'pic_uV'};
        if isCyclique(cfg, blocs{b}), mesures = {'pic_uV', 'rmsEssai_uV'}; end
        for me = 1:numel(mesures)
            for k = 1:nC
                X = matriceRep(Ai(sel & Ai.capteur == cfg.capteurs(k), :), ...
                    sujets, nR, mesures{me});
                r = tpn_icc(X, alpha);
                c(end+1, :) = ligneICC(blocs{b}, taches{t}, mesures{me}, cfg.capteurs(k), r); %#ok<AGROW>
            end
        end
    end
end
S.fiabiliteTaches = cell2table(c, 'VariableNames', varsICC('tache'));

% (b) par méthode : la valeur de la méthode recalculée répétition par
% répétition. Batterie : pour la répétition r, max sur les tâches du bloc.
% Seules les tâches disposant d'au moins nR répétitions chez ce sujet sont
% utilisées (mêmes tâches pour toutes les répétitions d'un sujet) ; le
% nombre de sujets à batterie incomplète est rapporté (nIncomplet).
c = {};
Xrep = cell(numel(cfg.methodes), nC);   % matrices sujets x répétitions (réutilisées en C5)
for m = 1:numel(cfg.methodes)
    M = cfg.methodes(m);
    B = cfg.blocs(strcmp({cfg.blocs.id}, M.bloc));
    for k = 1:nC
        a = Ai(strcmp(Ai.bloc, M.bloc) & Ai.capteur == cfg.capteurs(k), :);
        X = nan(numel(sujets), nR);
        incomplet = 0;
        for s = 1:numel(sujets)
            as = a(strcmp(a.sujet, sujets{s}), :);
            if isempty(as), continue, end
            switch M.valeur
                case 'batterie'
                    x = nan(nR, numel(B.taches));
                    for t = 1:numel(B.taches)
                        at = as(strcmp(as.tache, B.taches{t}), :);
                        reps = sort(at.rep);
                        if numel(reps) >= nR
                            for r = 1:nR
                                x(r, t) = at.pic_uV(at.rep == reps(r));
                            end
                        end
                    end
                    garde = all(~isnan(x), 1);
                    incomplet = incomplet + any(~garde);
                    if any(garde), X(s, :) = max(x(:, garde), [], 2)'; end
                case {'pic', 'moyenne'}
                    col = 'pic_uV';
                    if strcmp(M.valeur, 'moyenne'), col = 'rmsEssai_uV'; end
                    X(s, :) = matriceRep(as, sujets(s), nR, col);
                case 'tache'
                    X(s, :) = matriceRep(as(strcmp(as.tache, tpn_tache_muscle(cfg, M.bloc, k)), :), ...
                        sujets(s), nR, 'pic_uV');
            end
        end
        Xrep{m, k} = X; %#ok<AGROW>
        r = tpn_icc(X, alpha);
        c(end+1, :) = [ligneICC(M.id, M.valeur, '', cfg.capteurs(k), r), {incomplet}]; %#ok<AGROW>
    end
end
S.fiabiliteMethodes = cell2table(c, 'VariableNames', [varsICC('valeur'), {'nIncomplet'}]);
S.fiabiliteMethodes.mesure = [];
S.fiabiliteMethodes.Properties.VariableNames{1} = 'methode';

%% C5. Comparaison des méthodes alternatives entre elles ----------------------
% Aucune méthode alternative n'atteint la MVC (attendu) : la question est
% laquelle se comporte le mieux. Pour chaque muscle et chaque méthode de
% cfg.methodesComparees, quatre indicateurs (meilleur entre parenthèses) :
%   ICC21        fiabilité entre répétitions               (le plus haut)
%   CVintra      CV intra-sujet médian entre répétitions    (le plus bas)
%   rhoMVC       Spearman avec la MVC : même classement      (le plus haut)
%   CV_pctMVC    dispersion entre sujets du %MVC : un rapport
%                stable permet de relier la méthode à la MVC (le plus bas)
% + test apparié (Wilcoxon, Holm par muscle) du CV intra-sujet de
%   cfg.methodeTestee contre chacune des autres méthodes comparées.
if isfield(cfg, 'methodesComparees') && ~isempty(cfg.methodesComparees)
    comp = cfg.methodesComparees;
    crit = {'ICC21', 'CVintra_pct', 'rhoMVC', 'CV_pctMVC'};
    sens = [-1 1 -1 1];      % -1 : plus haut = meilleur
    c = {}; cvSuj = cell(numel(comp), nC);
    for k = 1:nC
        for j = 1:numel(comp)
            im = find(strcmp(mIds, comp{j}));
            X = Xrep{im, k};
            r = tpn_icc(X, alpha);
            cvs = 100 * std(X, 0, 2) ./ mean(X, 2);
            cvSuj{j, k} = cvs;
            x = V(:, im, k); y = V(:, iRef, k);
            ok = ~isnan(x) & ~isnan(y);
            rho = NaN;
            if nnz(ok) >= 4, rho = corr(x(ok), y(ok), 'Type', 'Spearman'); end
            pc = 100 * x(ok) ./ y(ok);
            c(end+1, :) = {comp{j}, cfg.capteurs(k), nnz(ok), median(pc), r.ICC21, ...
                median(cvs, 'omitnan'), rho, 100 * std(pc) / mean(pc)}; %#ok<AGROW>
        end
    end
    T = cell2table(c, 'VariableNames', [{'methode', 'capteur', 'n', 'mediane_pctMVC'}, crit]);
    % rang de chaque méthode par muscle et par critère (1 = meilleure)
    for q = 1:numel(crit)
        T.(['rang_' crit{q}]) = nan(height(T), 1);
        for k = 1:nC
            i = find(T.capteur == cfg.capteurs(k));
            [~, o] = sort(sens(q) * T.(crit{q})(i));
            T.(['rang_' crit{q}])(i(o)) = 1:numel(i);
        end
    end
    S.comparaison = T;
    % synthèse : nombre de muscles où la méthode est la meilleure, rang moyen
    c = {};
    for j = 1:numel(comp)
        t = T(strcmp(T.methode, comp{j}), :);
        for q = 1:numel(crit)
            rg = t.(['rang_' crit{q}]);
            c(end+1, :) = {comp{j}, crit{q}, nnz(rg == 1), mean(rg)}; %#ok<AGROW>
        end
    end
    S.comparaisonSynthese = cell2table(c, 'VariableNames', ...
        {'methode', 'critere', 'nMusclesMeilleure', 'rangMoyen'});
    % tests appariés du CV intra-sujet
    jt = find(strcmp(comp, cfg.methodeTestee));
    c = {};
    for k = 1:nC
        pk = []; lig = {};
        for j = setdiff(1:numel(comp), jt)
            a = cvSuj{jt, k}; b = cvSuj{j, k};
            ok = ~isnan(a) & ~isnan(b);
            p = NaN;
            if nnz(ok) >= 5, p = signrank(a(ok), b(ok)); end
            lig(end+1, :) = {cfg.capteurs(k), comp{jt}, comp{j}, nnz(ok), ...
                median(a(ok)), median(b(ok)), p}; %#ok<AGROW>
            pk(end+1) = p; %#ok<AGROW>
        end
        lig(:, end+1) = num2cell(holm(pk(:), ones(numel(pk), 1))); %#ok<AGROW>
        c = [c; lig]; %#ok<AGROW>
    end
    S.comparaisonTests = cell2table(c, 'VariableNames', {'capteur', 'methodeTestee', ...
        'autre', 'n', 'CVintraMedian_testee', 'CVintraMedian_autre', 'p_Wilcoxon', 'p_Holm'});
end

%% C3. Validité convergente ----------------------------------------------------
c = {};
for m1 = 1:numel(mIds)
    for m2 = m1+1:numel(mIds)
        for k = 1:nC
            x = V(:, m1, k); y = V(:, m2, k);
            ok = ~isnan(x) & ~isnan(y) & x > 0 & y > 0;
            n = nnz(ok);
            rho = NaN; p = NaN; biais = NaN; lim = [NaN NaN];
            if n >= 4
                [rho, p] = corr(x(ok), y(ok), 'Type', 'Spearman');
                d = log10(x(ok) ./ y(ok));
                biais = 10^mean(d);
                lim = 10.^(mean(d) + [-1.96 1.96] * std(d));
            end
            c(end+1, :) = {mIds{m1}, mIds{m2}, cfg.capteurs(k), n, rho, p, ...
                biais, lim(1), lim(2)}; %#ok<AGROW>
        end
    end
end
S.validite = cell2table(c, 'VariableNames', {'methodeA', 'methodeB', 'capteur', ...
    'n', 'rhoSpearman', 'p', 'ratioMoyen_A_sur_B', 'LoA_inf', 'LoA_sup'});

%% C4. Variabilité inter-individuelle de la tâche cible ------------------------
tc = cfg.tacheCible;
col = 'rmsEssai_uV';
if strcmp(tc.valeur, 'pic'), col = 'pic_uV'; end
c = {}; cs = {};
for k = 1:nC
    sel = strcmp(Ai.bloc, tc.bloc) & strcmp(Ai.tache, tc.tache) & Ai.capteur == cfg.capteurs(k);
    y = nan(numel(sujets), 1);
    for s = 1:numel(sujets)
        y(s) = mean(Ai.(col)(sel & strcmp(Ai.sujet, sujets{s})));
    end
    % normalisations possibles : brut + toutes les méthodes sauf celle qui
    % est identique à la tâche cible (rapport = 1 par construction)
    noms = {'brut_uV'}; Y = y;
    for m = 1:numel(cfg.methodes)
        M = cfg.methodes(m);
        if strcmp(M.bloc, tc.bloc) && strcmp(M.valeur, tc.valeur), continue, end
        noms{end+1} = M.id; %#ok<AGROW>
        Y(:, end+1) = 100 * y ./ V(:, m, k); %#ok<AGROW>
    end
    ok = all(~isnan(Y), 2);
    for j = 1:numel(noms)
        x = Y(ok, j);
        q = prctile(x, [25 75]);
        c(end+1, :) = {cfg.capteurs(k), noms{j}, nnz(ok), mean(x), std(x), ...
            100 * std(x) / mean(x), (q(2) - q(1)) / (q(2) + q(1))}; %#ok<AGROW>
        for s = find(ok)'
            cs(end+1, :) = {sujets{s}, cfg.capteurs(k), noms{j}, Y(s, j)}; %#ok<AGROW>
        end
    end
end
S.variabilite = cell2table(c, 'VariableNames', {'capteur', 'normalisation', ...
    'n', 'moyenne', 'sd', 'CV_pct', 'QCD'});
S.tacheCibleNormalisee = cell2table(cs, 'VariableNames', ...
    {'sujet', 'capteur', 'normalisation', 'valeur'});
S.methodeReference = refId;
end

% =========================================================================
function X = matriceRep(a, sujets, nR, col)
% Matrice sujets x nR : les nR premières répétitions (rep croissante).
X = nan(numel(sujets), nR);
for s = 1:numel(sujets)
    as = a(strcmp(a.sujet, sujets{s}), :);
    [~, o] = sort(as.rep);
    v = as.(col)(o);
    n = min(nR, numel(v));
    if numel(v) >= nR, X(s, 1:n) = v(1:n); end
end
end

function c = ligneICC(a, b, mesure, capteur, r)
c = {a, b, mesure, capteur, r.n, r.k, r.ICC21, r.ICC21_IC(1), r.ICC21_IC(2), ...
    r.ICC31, r.ICC31_IC(1), r.ICC31_IC(2), r.SEM, r.CVintra};
end

function v = varsICC(second)
v = {'bloc', second, 'mesure', 'capteur', 'n', 'k', 'ICC21', 'ICC21_inf', ...
    'ICC21_sup', 'ICC31', 'ICC31_inf', 'ICC31_sup', 'SEM_uV', 'CVintra_pct'};
end

function tf = isCyclique(cfg, blocId)
tf = strcmp(cfg.blocs(strcmp({cfg.blocs.id}, blocId)).type, 'cyclique');
end

function pa = holm(p, famille)
% Correction de Holm-Bonferroni au sein de chaque famille (ex. capteur).
pa = nan(size(p));
for f = unique(famille(:))'
    k = find(famille == f & ~isnan(p));
    [ps, o] = sort(p(k));
    m = numel(ps);
    adj = min(1, cummax((m - (1:m)' + 1) .* ps(:)));
    pa(k(o)) = adj;
end
end
