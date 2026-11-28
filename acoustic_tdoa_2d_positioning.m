%% Prueba_P1_2_corregido.m
% PRACTICA: DETERMINACIÓN DE POSICIÓN CON MEDIDAS DE TIEMPO DE VUELO
% PARTE 2 - Posicionamiento 2D con TDOA/TOA (dos grabaciones)
% Requiere:
%   - genera_codigos_GPS.m
%   - interpolacion_parabolica.m
% NOTA: uso conv(...,'valid') para correlación segura.

clear; close all; clc;

%% === Parámetros conocidos ===
Fs = 44100;      % Frecuencia de muestreo [Hz]
c  = 340;        % Velocidad del sonido [m/s]
D  = 1.10;       % Separación entre transmisores [m]
d  = 0.06;       % Separación entre micrófonos [m]
Nss = 8;         % Muestras por chip (6 u 8)
Fc  = 7500;      % Frecuencia portadora [Hz] (ajusta si corresponde)
rcos_r = 1;      % parámetro raíz coseno

%% === Generación de los códigos Gold (interpolados) ===
CGM = genera_codigos_GPS(Nss);   % devuelve matrix [Ncod x LenCod*Nss]
c1 = CGM(2,:);    % Código Gold 2 -> T1
c2 = CGM(10,:);   % Código Gold 10 -> T2

% Pulso raíz coseno (si rcosdesign no existe en tu Octave, puedes sustituir por vector simple)
try
    g = rcosdesign(rcos_r, 16, Nss, 'sqrt');  % Matlab
catch
    % Si no existe rcosdesign, usar simple impulso (no ideal pero funcional)
    g = ones(1,Nss); 
end
c1f = filter(g, 1, c1);
c2f = filter(g, 1, c2);

LenCod = 1023;
expected_period = LenCod * Nss; % muestras entre repeticiones ≈ 8184


%% === PROCESAMIENTO DE LA GRABACIÓN 1 (T1 activo) ===
fprintf('\nProcesando grabacion1.wav...\n');
[x1, Fs1] = audioread('grabacion1.wav');   % Asegúrate del nombre real
if Fs1 ~= Fs, Fs = Fs1; warning('Fs ajustado al del archivo'); end
r1_T1 = x1(:,1) - mean(x1(:,1));   % Micro izquierdo
r2_T1 = x1(:,2) - mean(x1(:,2));   % Micro derecho

% Demodulación (banda base compleja)
n1 = (0:length(r1_T1)-1)';
r1_T1bb = r1_T1 .* exp(-1j*2*pi*(Fc/Fs)*n1);
r2_T1bb = r2_T1 .* exp(-1j*2*pi*(Fc/Fs)*n1);

% Correlación segura (ventana 'valid' = deslizamiento completo)
xc11 = conv(r1_T1bb, conj(fliplr(c1f)), 'valid');
xc21 = conv(r2_T1bb, conj(fliplr(c1f)), 'valid');

% Detectar picos repetidos y seleccionar pareja coherente
[kf11, kf21, infoT1] = deal([]);
[kf11, kf21, infoT1] = detect_select_pair(xc11, xc21, expected_period, Fs);
t11 = kf11 / Fs; t21 = kf21 / Fs;
fprintf('T1→R1: kf11=%.3f samples (t=%.6f s)\n', kf11, t11);
fprintf('T1→R2: kf21=%.3f samples (t=%.6f s)\n', kf21, t21);

%% === PROCESAMIENTO DE LA GRABACIÓN 2 (T2 activo) ===
fprintf('\nProcesando grabacion3.wav...\n');
[x2, Fs2] = audioread('grabacion3.wav');   % Asegúrate del nombre real
if Fs2 ~= Fs, Fs = Fs2; warning('Fs ajustado al del archivo'); end
r1_T2 = x2(:,1) - mean(x2(:,1));
r2_T2 = x2(:,2) - mean(x2(:,2));

% Demodulación
n2 = (0:length(r1_T2)-1)';
r1_T2bb = r1_T2 .* exp(-1j*2*pi*(Fc/Fs)*n2);
r2_T2bb = r2_T2 .* exp(-1j*2*pi*(Fc/Fs)*n2);

% Correlaciones
xc12 = conv(r1_T2bb, conj(fliplr(c2f)), 'valid');
xc22 = conv(r2_T2bb, conj(fliplr(c2f)), 'valid');

% Detectar picos repetidos y seleccionar pareja coherente
[kf12, kf22, infoT2] = deal([]);
[kf12, kf22, infoT2] = detect_select_pair(xc12, xc22, expected_period, Fs);
t12 = kf12 / Fs; t22 = kf22 / Fs;
fprintf('T2→R1: kf12=%.3f samples (t=%.6f s)\n', kf12, t12);
fprintf('T2→R2: kf22=%.3f samples (t=%.6f s)\n', kf22, t22);

%% === POSICIONAMIENTO (Aproximación 1: TDOA) ===
fprintf('\nCalculando posición con TDOA...\n');

delta_t1 = t21 - t11;  % Para T1
delta_t2 = t22 - t12;  % Para T2

% Comprobar que valores son razonables
fprintf('Delta_t1 (s) = %.6e, Delta_t2 (s) = %.6e\n', delta_t1, delta_t2);

theta1 = asin(min(max(c * delta_t1 / d, -1), 1));
theta2 = asin(min(max(c * delta_t2 / d, -1), 1));

fprintf('θ1 = %.2f°, θ2 = %.2f°\n', rad2deg(theta1), rad2deg(theta2));

tan1 = tan(theta1);
tan2 = tan(theta2);
L = (D + d) / (tan1 + tan2);
h1 = L * tan1;

R1x = L - d/2;
R2x = L + d/2;
R1y = h1;
R2y = h1;

fprintf('Posición estimada:\n');
fprintf('R1 = (%.3f, %.3f) m\n', R1x, R1y);
fprintf('R2 = (%.3f, %.3f) m\n', R2x, R2y);

%% === FIGURAS PARA INSPECCIÓN ===
% Correlaciones T1
figure('Name','Correlaciones T1');
subplot(2,1,1); plot(abs(xc11)); hold on;
plot(infoT1.locs1, infoT1.pks1, 'rv'); plot(infoT1.best_pair(1), abs(xc11(infoT1.best_pair(1))), 'ko','MarkerFaceColor','k');
title('|xc11| T1 → R1'); xlabel('Muestras (valid)'); ylabel('Magnitud'); grid on;
subplot(2,1,2); plot(abs(xc21)); hold on;
plot(infoT1.locs2, infoT1.pks2, 'rv'); plot(infoT1.best_pair(2), abs(xc21(infoT1.best_pair(2))), 'ko','MarkerFaceColor','k');
title('|xc21| T1 → R2'); xlabel('Muestras (valid)'); ylabel('Magnitud'); grid on;

% Correlaciones T2
figure('Name','Correlaciones T2');
subplot(2,1,1); plot(abs(xc12)); hold on;
plot(infoT2.locs1, infoT2.pks1, 'rv'); plot(infoT2.best_pair(1), abs(xc12(infoT2.best_pair(1))), 'ko','MarkerFaceColor','k');
title('|xc12| T2 → R1'); xlabel('Muestras (valid)'); ylabel('Magnitud'); grid on;
subplot(2,1,2); plot(abs(xc22)); hold on;
plot(infoT2.locs2, infoT2.pks2, 'rv'); plot(infoT2.best_pair(2), abs(xc22(infoT2.best_pair(2))), 'ko','MarkerFaceColor','k');
title('|xc22| T2 → R2'); xlabel('Muestras (valid)'); ylabel('Magnitud'); grid on;

% Zoom en la pareja seleccionada T1
figure('Name','Zoom T1 pareja seleccionada');
k11z = infoT1.best_pair(1); k21z = infoT1.best_pair(2);
subplot(2,1,1); plot(abs(xc11(max(1,k11z-100):min(length(xc11),k11z+100)))); title('Zoom xc11');
subplot(2,1,2); plot(abs(xc21(max(1,k21z-100):min(length(xc21),k21z+100)))); title('Zoom xc21');

% Geometría
figure('Name','Geometría estimada'); hold on; axis equal; grid on;
plot([-D/2, D/2],[0,0],'rs','MarkerFaceColor','r','DisplayName','Transmisores');
plot([R1x, R2x],[R1y, R2y],'bo-','LineWidth',1.5,'MarkerFaceColor','b','DisplayName','Receptores estimados');
xlabel('x [m]'); ylabel('y [m]'); title('Posiciones estimadas'); legend('Location','best');

fprintf('\nScript completado. Revisa las gráficas para validar selección de picos.\n');

%% --- Función local: detectar picos y seleccionar pareja coherente ---
function [kf1, kf2, info] = detect_select_pair(xc1, xc2, expected_period, Fs)
    xe1 = abs(xc1);
    xe2 = abs(xc2);

    % parámetros
    min_prominence = 0.12;           % relativo, ajustar 0.05-0.2
    min_peak_distance = round(expected_period*0.8);

    % detectar picos (valores y posiciones)
    [pks1, locs1] = findpeaks(xe1, 'MinPeakProminence', min_prominence*max(xe1), 'MinPeakDistance', min_peak_distance);
    [pks2, locs2] = findpeaks(xe2, 'MinPeakProminence', min_prominence*max(xe2), 'MinPeakDistance', min_peak_distance);

    % si no detecta, relajar umbral
    if isempty(locs1)
        [pks1, locs1] = findpeaks(xe1, 'MinPeakProminence', 0.05*max(xe1));
    end
    if isempty(locs2)
        [pks2, locs2] = findpeaks(xe2, 'MinPeakProminence', 0.05*max(xe2));
    end

    % si aún vacío, escoger máximo global (fallback)
    if isempty(locs1)
        [pks1, locs1] = max(xe1); locs1 = find(xe1==locs1,1);
        pks1 = xe1(locs1);
    end
    if isempty(locs2)
        [pks2, locs2] = max(xe2); locs2 = find(xe2==locs2,1);
        pks2 = xe2(locs2);
    end

    % estimar periodo (opcional)
    if length(locs1) >= 2, est_period1 = median(diff(locs1)); else est_period1 = expected_period; end
    if length(locs2) >= 2, est_period2 = median(diff(locs2)); else est_period2 = expected_period; end

    % Buscar la mejor pareja: misma repetición -> dt pequeño (esperado ~ few samples)
    max_delta_samples = round(0.0006 * Fs); % tolerancia ≈ 0.6 ms (~26 muestras). Ajusta si quieres.
    best_pair = [];
    best_dt = Inf;
    for i=1:length(locs1)
        for j=1:length(locs2)
            dt = abs(locs2(j) - locs1(i));
            if dt < best_dt
                best_dt = dt;
                best_pair = [locs1(i), locs2(j), pks1(i), pks2(j)];
            end
        end
    end

    % Si la mejor dt es muy grande, puede que haya que elegir el primer pico de ambas señales
    if isempty(best_pair)
        % fallback: tomar máximos globales
        [~, idx1] = max(xe1); [~, idx2] = max(xe2);
        best_pair = [idx1, idx2, xe1(idx1), xe2(idx2)];
    end

    k1_init = best_pair(1);
    k2_init = best_pair(2);

    % interpolación parabólica (proteger bordes)
    if k1_init>1 && k1_init<length(xe1)
        delta1 = interpolacion_parabolica(xe1(k1_init-1:k1_init+1));
    else
        delta1 = 0;
    end
    if k2_init>1 && k2_init<length(xe2)
        delta2 = interpolacion_parabolica(xe2(k2_init-1:k2_init+1));
    else
        delta2 = 0;
    end

    kf1 = k1_init + delta1;
    kf2 = k2_init + delta2;

    info.locs1 = locs1; info.pks1 = pks1;
    info.locs2 = locs2; info.pks2 = pks2;
    info.best_pair = best_pair;
    info.best_dt_samples = best_dt;
    info.est_period = [est_period1, est_period2];
end
