function [x, rmsGl] = tpn_pretraitement(emg, fs, sig)
% TPN_PRETRAITEMENT  Chaîne de traitement commune à tous les essais.
%
%  1. Retrait de l'offset (moyenne de l'essai)
%  2. Filtre Butterworth passe-bande sig.passeBande, ordre sig.ordreFiltre,
%     appliqué aller-retour (filtfilt : déphasage nul, atténuation doublée)
%  3. (option) coupe-bande 50 Hz, Q = 35
%  4. Rognage de sig.rogneBords secondes à chaque extrémité (transitoires)
%  5. RMS glissante centrée sur sig.fenetreRMS secondes ; seules les
%     fenêtres complètes sont conservées ('Endpoints','discard')
%
% Entrées : emg [N x C] en mV, fs en Hz.
% Sorties : x signal filtré rogné [mV], rmsGl RMS glissante [mV].

x = emg;
if sig.retirerMoyenne
    x = x - mean(x, 1, 'omitnan');
end
% butter() en mode 'bandpass' double l'ordre : n = ordre/2
[b, a] = butter(sig.ordreFiltre / 2, sig.passeBande / (fs / 2), 'bandpass');
col = ~all(isnan(x), 1);
x(:, col) = filtfilt(b, a, x(:, col));
if sig.notch50
    w0 = 50 / (fs / 2);
    [bn, an] = iirnotch(w0, w0 / 35);
    x(:, col) = filtfilt(bn, an, x(:, col));
end
nR = round(sig.rogneBords * fs);
x = x(nR+1:end-nR, :);
w = round(sig.fenetreRMS * fs);
rmsGl = sqrt(movmean(x.^2, w, 1, 'Endpoints', 'discard'));
end
