function WAVEAudioVerarbeitung
    % Hauptfigur erstellen
    hauptFigur = figure('Name', 'Komplette WAV-Audioverarbeitung', ...
                       'Position', [100 100 1200 800], ...
                       'NumberTitle', 'off', ...
                       'MenuBar', 'none', ...
                       'ToolBar', 'none');

    % Datenstruktur initialisieren
    audioDaten = struct(...
        'OriginalDaten', [], 'ModifizierteDaten', [], 'Abtastrate', [], ...
        'AnzahlKanaele', 0, 'BitsProSample', 0, ...
        'Dateiname', '', 'Dateipfad', '', ...
        'YAchsenLimit', [-1 1], 'Merkmale', struct(), 'Analysen', struct(), ...
        'AchseZeit', [], 'AchseSpektrogramm', [], 'AchseMel', [], 'AchseMFCC', [], ...
        'AchseMerkmale', [], 'Achse3D', [], 'Player', [], 'PlayerOriginal', []);

    % Parameter für Edge-ML-Merkmalsextraktion
    audioDaten.Parameter = struct(...
        'FensterLaenge', 0.025, ...     % 25ms Fensterlänge (Standard für Sprache)
        'FensterUeberlappung', 0.010, ... % 10ms Überlappung
        'AnzahlFilterbaenke', 40, ...    % Anzahl Mel-Filterbänke
        'MindestFrequenz', 50, ...       % Untere Frequenzgrenze
        'MaximalFrequenz', 4000, ...     % Obere Frequenzgrenze (4kHz für Mikrocontroller)
        'AnzahlZepstral', 13, ...        % Anzahl Zepstralkoeffizienten
        'DeltaFenster', 2, ...           % Fenster für Delta-Merkmale
        'Glaettungsfaktor', 0.1, ...     % Glättungsfaktor
        'Lautstaerke', 0.8 ...           % Wiedergabelautstärke (0-1)
    );

    % UI-Elemente erstellen
    erstelleHauptUI(hauptFigur);
    
    %% UI-Erstellungsfunktionen
    function erstelleHauptUI(fig)
        % Steuerungsbereich
        steuerungsPanel = uipanel(fig, 'Position', [0.02 0.75 0.96 0.23], 'Title', 'Steuerung');
        
        % Dateioperationen
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Datei laden', ...
                 'Position', [20 100 100 30], ...
                 'Callback', @audioLaden);
             
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Speichern unter', ...
                 'Position', [20 60 100 30], ...
                 'Callback', @audioSpeichern);
        
        % Abspielsteuerung
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Original abspielen', ...
                 'Position', [140 100 120 30], ...
                 'Callback', @spieleOriginal);
        
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Bearbeitet abspielen', ...
                 'Position', [140 60 120 30], ...
                 'Callback', @spieleModifiziert);
        
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Stopp', ...
                 'Position', [270 100 80 30], ...
                 'Callback', @stoppeWiedergabe);
        
        uicontrol(steuerungsPanel, 'Style', 'text', ...
                 'String', 'Lautstärke:', ...
                 'Position', [270 70 60 20]);
             
        uicontrol(steuerungsPanel, 'Style', 'slider', ...
                 'Min', 0, 'Max', 1, 'Value', audioDaten.Parameter.Lautstaerke, ...
                 'Position', [330 70 80 20], ...
                 'Tag', 'lautstaerkeSlider', ...
                 'Callback', @aktualisiereLautstaerke);
        
        % Bearbeitungstools
        uicontrol(steuerungsPanel, 'Style', 'text', ...
                 'String', 'Glättungsfaktor (0-1):', ...
                 'Position', [430 130 120 20]);
             
        uicontrol(steuerungsPanel, 'Style', 'edit', ...
                 'String', num2str(audioDaten.Parameter.Glaettungsfaktor), ...
                 'Position', [550 130 50 20], ...
                 'Tag', 'glaettungsfaktorEingabe', ...
                 'Callback', @aktualisiereParameter);
        
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Glätten', ...
                 'Position', [610 100 80 30], ...
                 'Callback', @glaetteAudio);
        
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Zurücksetzen', ...
                 'Position', [610 60 80 30], ...
                 'Callback', @setzeAudioZurueck);
        
        % Feature-Export für Edge Impulse
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Merkmale exportieren', ...
                 'Position', [710 100 120 30], ...
                 'Callback', @exportiereMerkmale);
        
        % Parameteranpassung
        parameterListe = {'FensterLaenge', 'Fenster Länge (s):'; 
                          'FensterUeberlappung', 'Fenster Überlappung (s):';
                          'AnzahlFilterbaenke', 'Anzahl Filterbänke:';
                          'MaximalFrequenz', 'Max Frequenz (Hz):'};
        
        for i = 1:size(parameterListe,1)
            uicontrol(steuerungsPanel, 'Style', 'text', ...
                     'String', parameterListe{i,2}, ...
                     'Position', [850 130-(i-1)*30 150 20]);
                 
            uicontrol(steuerungsPanel, 'Style', 'edit', ...
                     'String', num2str(audioDaten.Parameter.(parameterListe{i,1})), ...
                     'Position', [1000 130-(i-1)*30 50 20], ...
                     'Tag', [parameterListe{i,1} 'Eingabe'], ...
                     'Callback', @aktualisiereParameter);
        end
        
        % Analysebereich
        tabGruppe = uitabgroup(fig, 'Position', [0.02 0.02 0.96 0.73]);
        
        % Tabs für verschiedene Analysen
        zeitTab = uitab(tabGruppe, 'Title', 'Zeitverlauf');
        audioDaten.AchseZeit = axes('Parent', zeitTab, 'Position', [0.1 0.1 0.85 0.8]);
        
        spektrogrammTab = uitab(tabGruppe, 'Title', 'Spektrogramm');
        audioDaten.AchseSpektrogramm = axes('Parent', spektrogrammTab, 'Position', [0.1 0.1 0.85 0.8]);
        
        melTab = uitab(tabGruppe, 'Title', 'Mel-Spektrogramm');
        audioDaten.AchseMel = axes('Parent', melTab, 'Position', [0.1 0.1 0.85 0.8]);
        
        mfccTab = uitab(tabGruppe, 'Title', 'MFCC');
        audioDaten.AchseMFCC = axes('Parent', mfccTab, 'Position', [0.1 0.1 0.85 0.8]);
        
        merkmaleTab = uitab(tabGruppe, 'Title', 'Edge ML Merkmale');
        audioDaten.AchseMerkmale = axes('Parent', merkmaleTab, 'Position', [0.1 0.1 0.85 0.8]);
        
        analyse3DTab = uitab(tabGruppe, 'Title', '3D Frequenzanalyse');
        audioDaten.Achse3D = axes('Parent', analyse3DTab, 'Position', [0.1 0.1 0.85 0.8]);
    end

    %% Audiowiedergabe-Funktionen
    function spieleOriginal(~, ~)
        if isempty(audioDaten.OriginalDaten)
            return;
        end
        
        stoppeWiedergabe();
        audioDaten.PlayerOriginal = audioplayer(audioDaten.OriginalDaten * audioDaten.Parameter.Lautstaerke, audioDaten.Abtastrate);
        play(audioDaten.PlayerOriginal);
    end

    function spieleModifiziert(~, ~)
        if isempty(audioDaten.ModifizierteDaten)
            return;
        end
        
        stoppeWiedergabe();
        audioDaten.Player = audioplayer(audioDaten.ModifizierteDaten * audioDaten.Parameter.Lautstaerke, audioDaten.Abtastrate);
        play(audioDaten.Player);
    end

    function stoppeWiedergabe(~, ~)
        if ~isempty(audioDaten.Player) && isplaying(audioDaten.Player)
            stop(audioDaten.Player);
        end
        if ~isempty(audioDaten.PlayerOriginal) && isplaying(audioDaten.PlayerOriginal)
            stop(audioDaten.PlayerOriginal);
        end
    end

    function aktualisiereLautstaerke(quelle, ~)
        audioDaten.Parameter.Lautstaerke = get(quelle, 'Value');
        
        if ~isempty(audioDaten.Player) && isplaying(audioDaten.Player)
            stop(audioDaten.Player);
            audioDaten.Player = audioplayer(audioDaten.ModifizierteDaten * audioDaten.Parameter.Lautstaerke, audioDaten.Abtastrate);
            play(audioDaten.Player);
        end
        
        if ~isempty(audioDaten.PlayerOriginal) && isplaying(audioDaten.PlayerOriginal)
            stop(audioDaten.PlayerOriginal);
            audioDaten.PlayerOriginal = audioplayer(audioDaten.OriginalDaten * audioDaten.Parameter.Lautstaerke, audioDaten.Abtastrate);
            play(audioDaten.PlayerOriginal);
        end
    end

    %% Kernfunktionen
    function audioLaden(~, ~)
        [datei, pfad] = uigetfile({'*.wav;*.WAV', 'WAV-Audiodateien (*.wav, *.WAV)'}, 'WAV-Datei auswählen');
        if isequal(datei, 0)
            return;
        end
        
        try
            [daten, abtastrate, bits] = leseWavDatei(fullfile(pfad, datei));
            
            if isempty(daten)
                error('Die Datei enthält keine Audiodaten');
            end
            
            if abtastrate <= 0
                error('Ungültige Abtastrate: %f Hz', abtastrate);
            end
            
            % Mono-Konvertierung und Normalisierung
            if size(daten, 2) == 2
                daten = mean(daten, 2);
                audioDaten.AnzahlKanaele = 2;
            else
                audioDaten.AnzahlKanaele = 1;
            end
            
            daten = daten/max(abs(daten(:)));
            
            % Daten speichern
            audioDaten.OriginalDaten = daten;
            audioDaten.ModifizierteDaten = daten;
            audioDaten.Abtastrate = abtastrate;
            audioDaten.BitsProSample = bits;
            audioDaten.Dateiname = datei;
            audioDaten.Dateipfad = pfad;
            
            % Automatische Skalierung
            automatischeSkalierung();
            
            % Analysen durchführen
            fuehreKlassischeAnalysenDurch();
            extrahiereEdgeMLMerkmale();
            fuehre3DAnalyseDurch();
            
            % Plots aktualisieren
            aktualisiereAlleDarstellungen();
            
            disp(['Erfolgreich geladen: ' fullfile(pfad, datei)]);
            disp(['Abtastrate: ' num2str(abtastrate) ' Hz']);
            disp(['Bit-Tiefe: ' num2str(bits) ' bit']);
            disp(['Kanäle: ' num2str(audioDaten.AnzahlKanaele)]);
            disp(['Dauer: ' num2str(length(daten)/abtastrate) ' Sekunden']);
            
        catch ME
            errordlg(sprintf('Fehler beim Laden:\n%s', ME.message), 'Dateifehler');
            disp(['FEHLER: ' ME.message]);
            for k = 1:length(ME.stack)
                disp(['  in ' ME.stack(k).name ' (Zeile ' num2str(ME.stack(k).line) ')']);
            end
        end
    end

    function audioSpeichern(~, ~)
        if isempty(audioDaten.ModifizierteDaten)
            errordlg('Keine Audiodaten zum Speichern vorhanden!', 'Speicherfehler');
            return;
        end
        
        [datei, pfad] = uiputfile({'*.wav', 'WAV-Dateien (*.wav)'}, ...
                                'Audio speichern unter', ...
                                [audioDaten.Dateiname(1:end-4) '_modified.wav']);
        if isequal(datei, 0)
            disp('Speichern abgebrochen');
            return;
        end
        
        try
            schreibeWavDatei(fullfile(pfad, datei), audioDaten.ModifizierteDaten, audioDaten.Abtastrate, audioDaten.BitsProSample);
            msgbox(sprintf('Audio erfolgreich gespeichert als:\n%s', fullfile(pfad, datei)), 'Speichern erfolgreich');
        catch ME
            errordlg(sprintf('Fehler beim Speichern:\n%s', ME.message), 'Speicherfehler');
        end
    end

    function setzeAudioZurueck(~, ~)
        if isempty(audioDaten.OriginalDaten)
            return;
        end
        
        audioDaten.ModifizierteDaten = audioDaten.OriginalDaten;
        
        % Analysen neu durchführen
        fuehreKlassischeAnalysenDurch();
        extrahiereEdgeMLMerkmale();
        fuehre3DAnalyseDurch();
        
        % Plots aktualisieren
        aktualisiereAlleDarstellungen();
    end

    function fuehreKlassischeAnalysenDurch()
        % Zeitbereichsanalyse
        audioDaten.Analysen.Zeitverlauf = audioDaten.ModifizierteDaten;
        
        % Spektrogramm
        [audioDaten.Analysen.Spektrogramm, audioDaten.Analysen.Frequenzen, audioDaten.Analysen.Zeitpunkte] = ...
            berechneSpektrogramm(audioDaten.ModifizierteDaten, audioDaten.Abtastrate);
        
        % Mel-Spektrogramm
        audioDaten.Analysen.MelSpektrogramm = ...
            berechneMelSpektrogramm(audioDaten.ModifizierteDaten, audioDaten.Abtastrate);
        
        % MFCC (klassisch)
        audioDaten.Analysen.MFCC = ...
            berechneMFCC(audioDaten.ModifizierteDaten, audioDaten.Abtastrate);
    end

    function fuehre3DAnalyseDurch()
        % Alternative 3D-Analyse ohne Wavelet Toolbox
        if isempty(audioDaten.ModifizierteDaten)
            return;
        end
        
        % Parameter für die FFT-basierte Analyse
        fensterGroesse = 1024;
        ueberlappung = 512;
        nfft = 4096;
        
        % Spektrogramm mit höherer Frequenzauflösung berechnen
        [S, F, T] = spectrogram(audioDaten.ModifizierteDaten, fensterGroesse, ueberlappung, nfft, audioDaten.Abtastrate);
        
        % Nur den interessanten Frequenzbereich behalten
        frequenzIndizes = F >= audioDaten.Parameter.MindestFrequenz & F <= audioDaten.Parameter.MaximalFrequenz;
        F = F(frequenzIndizes);
        S = abs(S(frequenzIndizes,:));
        
        % Für 3D-Plot vorbereiten
        [X, Y] = meshgrid(T, F);
        Z = 20*log10(S + eps);
        
        % Ergebnisse speichern
        audioDaten.Analysen.Wavelet3D.X = X;
        audioDaten.Analysen.Wavelet3D.Y = Y;
        audioDaten.Analysen.Wavelet3D.Z = Z;
    end

    function extrahiereEdgeMLMerkmale()
        % Parameter
        fensterGroesse = round(audioDaten.Parameter.FensterLaenge * audioDaten.Abtastrate);
        fensterSchritt = round((audioDaten.Parameter.FensterLaenge - audioDaten.Parameter.FensterUeberlappung) * audioDaten.Abtastrate);
        
        % Framing des Signals (wie auf Arduino)
        frames = buffer(audioDaten.ModifizierteDaten, fensterGroesse, fensterGroesse-fensterSchritt, 'nodelay');
        
        % Berechne Features für jeden Frame (ähnlich wie Edge Impulse)
        anzahlFrames = size(frames, 2);
        mfccMerkmale = zeros(audioDaten.Parameter.AnzahlZepstral, anzahlFrames);
        spektraleMerkmale = zeros(5, anzahlFrames); % Energie, Spectral Centroid, Spread, Flux, Entropy
        
        for i = 1:anzahlFrames
            frame = frames(:,i);
            
            % 1. Vorverarbeitung: DC-Offset entfernen
            frame = frame - mean(frame);
            
            % 2. Fensterung (Hamming Window)
            fenster = hamming(length(frame));
            frame = frame .* fenster;
            
            % 3. FFT berechnen
            nfft = 2^nextpow2(length(frame));
            fftFrame = fft(frame, nfft);
            leistungsspektrum = abs(fftFrame(1:nfft/2+1)).^2;
            frequenzAchse = (0:nfft/2)*audioDaten.Abtastrate/nfft;
            
            % 4. MFCC berechnen (lightweight Version für Mikrocontroller)
            mfccMerkmale(:,i) = berechneLeichtgewichtMFCC(leistungsspektrum, frequenzAchse);
            
            % 5. Zusätzliche spektrale Features (wie in Edge Impulse)
            spektraleMerkmale(:,i) = berechneSpektraleMerkmale(leistungsspektrum, frequenzAchse);
        end
        
        % Delta-Features berechnen (Änderung der Features über Zeit)
        deltaMerkmale = berechneDeltaMerkmale(mfccMerkmale, audioDaten.Parameter.DeltaFenster);
        deltaDeltaMerkmale = berechneDeltaMerkmale(deltaMerkmale, audioDaten.Parameter.DeltaFenster);
        
        % Alle Features zusammenführen
        audioDaten.Merkmale.MFCC = mfccMerkmale;
        audioDaten.Merkmale.Spektral = spektraleMerkmale;
        audioDaten.Merkmale.Delta = deltaMerkmale;
        audioDaten.Merkmale.DeltaDelta = deltaDeltaMerkmale;
        audioDaten.Merkmale.Kombiniert = [mfccMerkmale; spektraleMerkmale; deltaMerkmale; deltaDeltaMerkmale];
        
        % Zeitachse für Features
        audioDaten.Merkmale.Zeit = (0:anzahlFrames-1) * fensterSchritt/audioDaten.Abtastrate + fensterGroesse/(2*audioDaten.Abtastrate);
    end

    function mfcc = berechneLeichtgewichtMFCC(leistungsspektrum, frequenzAchse)
        % Lightweight MFCC Berechnung (optimiert für Mikrocontroller)
        
        % 1. Mel-Filterbank anwenden
        melFilter = entwerfeMelFilterbank(audioDaten.Abtastrate, length(leistungsspektrum)*2-2, ...
                    audioDaten.Parameter.AnzahlFilterbaenke, audioDaten.Parameter.MindestFrequenz, audioDaten.Parameter.MaximalFrequenz);
        melEnergie = melFilter * leistungsspektrum;
        
        % 2. Logarithmieren
        logMelEnergie = log(melEnergie + eps);
        
        % 3. DCT anwenden (nur erste Koeffizienten)
        mfcc = dct(logMelEnergie);
        mfcc = mfcc(1:audioDaten.Parameter.AnzahlZepstral);
    end

    function merkmale = berechneSpektraleMerkmale(leistungsspektrum, frequenzAchse)
        % Berechnet zusätzliche spektrale Features (wie in Edge Impulse)
        
        % Gesamtenergie
        gesamtEnergie = sum(leistungsspektrum);
        
        % Spektrales Zentrum (Spectral Centroid)
        if gesamtEnergie > 0
            spektralesZentrum = sum(leistungsspektrum .* frequenzAchse') / gesamtEnergie;
        else
            spektralesZentrum = 0;
        end
        
        % Spektrale Breite (Spectral Spread)
        if gesamtEnergie > 0
            spektraleBreite = sqrt(sum(leistungsspektrum .* (frequenzAchse' - spektralesZentrum).^2) / gesamtEnergie);
        else
            spektraleBreite = 0;
        end
        
        % Spektrale Fluss (Spectral Flux) - benötigt vorherigen Frame
        persistent vorherigesSpektrum;
        if isempty(vorherigesSpektrum)
            spektralerFluss = 0;
        else
            spektralerFluss = sum((leistungsspektrum - vorherigesSpektrum).^2);
        end
        vorherigesSpektrum = leistungsspektrum;
        
        % Spektrale Entropie
        normalisiertesSpektrum = leistungsspektrum / (gesamtEnergie + eps);
        spektraleEntropie = -sum(normalisiertesSpektrum .* log2(normalisiertesSpektrum + eps));
        
        % Features zusammenfassen
        merkmale = [gesamtEnergie; spektralesZentrum; spektraleBreite; spektralerFluss; spektraleEntropie];
    end

    function delta = berechneDeltaMerkmale(merkmale, fenster)
        % Berechnet Delta-Merkmale (Änderung über Zeit)
        [anzahlMerkmale, anzahlFrames] = size(merkmale);
        delta = zeros(anzahlMerkmale, anzahlFrames);
        
        for t = 1:anzahlFrames
            % Fenster für Delta-Berechnung
            startIndex = max(1, t - fenster);
            endeIndex = min(anzahlFrames, t + fenster);
            
            % Numerische Ableitung
            zaehler = sum((startIndex:endeIndex) .* merkmale(:,startIndex:endeIndex), 2);
            nenner = sum((startIndex:endeIndex).^2);
            
            delta(:,t) = zaehler / (nenner + eps);
        end
    end

    function glaetteAudio(~, ~)
        if isempty(audioDaten.ModifizierteDaten), return; end
        
        alpha = audioDaten.Parameter.Glaettungsfaktor;
        if isnan(alpha) || alpha < 0 || alpha > 1
            errordlg('Ungültiger Glättungsfaktor (0-1)!');
            return;
        end
        
        [anzahlSamples, anzahlKanaele] = size(audioDaten.ModifizierteDaten);
        geglaettet = zeros(anzahlSamples, anzahlKanaele);
        geglaettet(1,:) = audioDaten.ModifizierteDaten(1,:);
        
        for i = 2:anzahlSamples
            geglaettet(i,:) = alpha * audioDaten.ModifizierteDaten(i,:) + (1-alpha) * geglaettet(i-1,:);
        end
        
        audioDaten.ModifizierteDaten = geglaettet;
        
        % Analysen und Plots aktualisieren
        fuehreKlassischeAnalysenDurch();
        extrahiereEdgeMLMerkmale();
        fuehre3DAnalyseDurch();
        aktualisiereAlleDarstellungen();
    end

    function aktualisiereAlleDarstellungen()
        % Zeitverlauf
        darstelleZeitverlauf();
        
        % Spektrogramm
        darstelleSpektrogramm();
        
        % Mel-Spektrogramm
        darstelleMelSpektrogramm();
        
        % MFCC (klassisch)
        darstelleMFCC();
        
        % Edge ML Features
        darstelleMerkmale();
        
        % 3D Frequenzanalyse
        darstelle3DAnalyse();
    end

    %% Klassische Analysefunktionen
    function [S, F, T] = berechneSpektrogramm(daten, fs)
        fenster = hamming(1024);
        nfft = 1024;
        ueberlappung = 512;
        
        % Eigenimplementierung der STFT
        [S, F, T] = meineSTFT(daten, fs, fenster, ueberlappung, nfft);
        S = 20*log10(abs(S) + eps);
    end

    function melSpec = berechneMelSpektrogramm(daten, fs)
        % Implementierung der Mel-Filterbank
        anzahlBands = 40;
        [melFilter, ~] = entwerfeMelFilterbank(fs, 1024, anzahlBands);
        
        % Anwendung der Filterbank
        [S, ~, ~] = meineSTFT(daten, fs, hamming(1024), 512, 1024);
        melSpec = melFilter * abs(S);
        melSpec = 20*log10(melSpec + eps);
    end

    function mfcc = berechneMFCC(daten, fs)
        % Berechnung der MFCCs aus Mel-Spektrogramm
        melSpec = berechneMelSpektrogramm(daten, fs);
        mfcc = dct(log(melSpec + eps))';
        mfcc = mfcc(:,1:13); % Erste 13 Koeffizienten
    end

    %% Eigene STFT Implementierung
    function [S, F, T] = meineSTFT(x, fs, fenster, ueberlappung, nfft)
        fenster = fenster(:);
        fensterLaenge = length(fenster);
        schritt = fensterLaenge - ueberlappung;
        
        % Framing
        frames = buffer(x, fensterLaenge, ueberlappung, 'nodelay');
        frames = frames .* fenster;
        
        % FFT
        S = fft(frames, nfft);
        S = S(1:nfft/2+1, :);
        
        % Frequenz- und Zeitachsen
        F = linspace(0, fs/2, nfft/2+1);
        T = (0:size(S,2)-1) * schritt / fs;
    end

    %% Plotfunktionen
    function darstelleZeitverlauf()
        cla(audioDaten.AchseZeit);
        zeit = (0:length(audioDaten.ModifizierteDaten)-1)/audioDaten.Abtastrate;
        plot(audioDaten.AchseZeit, zeit, audioDaten.ModifizierteDaten);
        title(audioDaten.AchseZeit, 'Zeitverlauf');
        xlabel(audioDaten.AchseZeit, 'Zeit [s]');
        ylabel(audioDaten.AchseZeit, 'Amplitude');
        grid(audioDaten.AchseZeit, 'on');
        xlim(audioDaten.AchseZeit, [0 zeit(end)]);
        ylim(audioDaten.AchseZeit, audioDaten.YAchsenLimit);
    end

    function darstelleSpektrogramm()
        cla(audioDaten.AchseSpektrogramm);
        imagesc(audioDaten.AchseSpektrogramm, audioDaten.Analysen.Zeitpunkte, audioDaten.Analysen.Frequenzen, real(audioDaten.Analysen.Spektrogramm));
        axis(audioDaten.AchseSpektrogramm, 'xy');
        colorbar(audioDaten.AchseSpektrogramm);
        title(audioDaten.AchseSpektrogramm, 'Spektrogramm (dB)');
        xlabel(audioDaten.AchseSpektrogramm, 'Zeit [s]');
        ylabel(audioDaten.AchseSpektrogramm, 'Frequenz [Hz]');
        colormap(audioDaten.AchseSpektrogramm, 'jet');
    end

    function darstelleMelSpektrogramm()
        cla(audioDaten.AchseMel);
        imagesc(audioDaten.AchseMel, audioDaten.Analysen.Zeitpunkte, 1:size(audioDaten.Analysen.MelSpektrogramm,1), real(audioDaten.Analysen.MelSpektrogramm));
        axis(audioDaten.AchseMel, 'xy');
        colorbar(audioDaten.AchseMel);
        title(audioDaten.AchseMel, 'Mel-Spektrogramm (dB)');
        xlabel(audioDaten.AchseMel, 'Zeit [s]');
        ylabel(audioDaten.AchseMel, 'Mel-Band');
        colormap(audioDaten.AchseMel, 'jet');
    end

    function darstelleMFCC()
        cla(audioDaten.AchseMFCC);
        imagesc(audioDaten.AchseMFCC, audioDaten.Analysen.Zeitpunkte, 1:13, real(audioDaten.Analysen.MFCC'));
        axis(audioDaten.AchseMFCC, 'xy');
        colorbar(audioDaten.AchseMFCC);
        title(audioDaten.AchseMFCC, 'MFCC-Koeffizienten');
        xlabel(audioDaten.AchseMFCC, 'Zeit [s]');
        ylabel(audioDaten.AchseMFCC, 'MFCC-Koeffizient');
        colormap(audioDaten.AchseMFCC, 'jet');
    end

    function darstelleMerkmale()
        cla(audioDaten.AchseMerkmale);
        
        % Wichtige Features auswählen
        merkmaleZumPlotten = [audioDaten.Merkmale.MFCC(1:3,:);  % Erste 3 MFCCs
                       audioDaten.Merkmale.Spektral(1:2,:); % Energie und Spectral Centroid
                       audioDaten.Merkmale.Delta(1,:)];     % Erste Delta MFCC
        
        % Feature-Namen für Legende
        merkmalNamen = {'MFCC1', 'MFCC2', 'MFCC3', 'Energie', 'Spektrales Zentrum', 'Delta MFCC1'};
        
        % Normalisierung für bessere Darstellung
        normalisierteMerkmale = zeros(size(merkmaleZumPlotten));
        for i = 1:size(merkmaleZumPlotten,1)
            normalisierteMerkmale(i,:) = (merkmaleZumPlotten(i,:) - mean(merkmaleZumPlotten(i,:))) / std(merkmaleZumPlotten(i,:)+eps);
        end
        
        % Features plotten
        hold(audioDaten.AchseMerkmale, 'on');
        farben = lines(size(normalisierteMerkmale,1));
        for i = 1:size(normalisierteMerkmale,1)
            plot(audioDaten.AchseMerkmale, audioDaten.Merkmale.Zeit, normalisierteMerkmale(i,:), ...
                'Color', farben(i,:), 'LineWidth', 1.5, 'DisplayName', merkmalNamen{i});
        end
        hold(audioDaten.AchseMerkmale, 'off');
        
        title(audioDaten.AchseMerkmale, 'Edge ML Merkmale (normalisiert)');
        xlabel(audioDaten.AchseMerkmale, 'Zeit [s]');
        ylabel(audioDaten.AchseMerkmale, 'Normalisierter Wert');
        grid(audioDaten.AchseMerkmale, 'on');
        legend(audioDaten.AchseMerkmale, 'show');
        xlim(audioDaten.AchseMerkmale, [0 audioDaten.Merkmale.Zeit(end)]);
    end

    function darstelle3DAnalyse()
        cla(audioDaten.Achse3D);
        
        if isempty(audioDaten.Analysen.Wavelet3D)
            return;
        end
        
        % 3D-Oberflächenplot der Wavelet-Transformation
        surf(audioDaten.Achse3D, audioDaten.Analysen.Wavelet3D.X, audioDaten.Analysen.Wavelet3D.Y, audioDaten.Analysen.Wavelet3D.Z, ...
            'EdgeColor', 'none');
        
        view(audioDaten.Achse3D, 45, 30);
        axis(audioDaten.Achse3D, 'tight');
        colormap(audioDaten.Achse3D, 'jet');
        colorbar(audioDaten.Achse3D);
        
        title(audioDaten.Achse3D, '3D Frequenzanalyse (Wavelet-Transformation)');
        xlabel(audioDaten.Achse3D, 'Zeit [s]');
        ylabel(audioDaten.Achse3D, 'Frequenz [Hz]');
        zlabel(audioDaten.Achse3D, 'Amplitude [dB]');
        
        % Log-Skala für Frequenzachse
        set(audioDaten.Achse3D, 'YScale', 'log');
        yticks = [50 100 200 500 1000 2000 4000];
        set(audioDaten.Achse3D, 'YTick', yticks);
        set(audioDaten.Achse3D, 'YTickLabel', arrayfun(@num2str, yticks, 'UniformOutput', false));
    end

    %% Exportfunktionen
    function exportiereMerkmale(~, ~)
        if isempty(audioDaten.Merkmale)
            errordlg('Keine Merkmale zum Exportieren vorhanden!', 'Exportfehler');
            return;
        end
        
        % Dateinamen vorschlagen
        [~,name] = fileparts(audioDaten.Dateiname);
        standardName = [name '_merkmale.csv'];
        
        % Speicherort auswählen
        [datei, pfad] = uiputfile('*.csv', 'Merkmale speichern als', standardName);
        if isequal(datei, 0)
            disp('Feature-Export abgebrochen');
            return;
        end
        
        % Features in Tabelle umwandeln
        merkmalTabelle = array2table(audioDaten.Merkmale.Kombiniert');
        
        % Spaltennamen generieren
        spaltenNamen = {};
        
        % MFCCs
        for i = 1:size(audioDaten.Merkmale.MFCC,1)
            spaltenNamen{end+1} = sprintf('mfcc_%d', i);
        end
        
        % Spektrale Features
        spektraleNamen = {'energie', 'spektrales_zentrum', 'spektrale_breite', 'spektraler_fluss', 'spektrale_entropie'};
        for i = 1:length(spektraleNamen)
            spaltenNamen{end+1} = spektraleNamen{i};
        end
        
        % Delta Features
        for i = 1:size(audioDaten.Merkmale.Delta,1)
            spaltenNamen{end+1} = sprintf('delta_mfcc_%d', i);
        end
        
        % Delta-Delta Features
        for i = 1:size(audioDaten.Merkmale.DeltaDelta,1)
            spaltenNamen{end+1} = sprintf('delta_delta_mfcc_%d', i);
        end
        
        % Spaltennamen zuweisen
        merkmalTabelle.Properties.VariableNames = spaltenNamen;
        
        % Zeitstempel hinzufügen
        merkmalTabelle.zeit = audioDaten.Merkmale.Zeit';
        
        % In CSV schreiben
        writetable(merkmalTabelle, fullfile(pfad, datei));
        
        msgbox(sprintf('Merkmale erfolgreich exportiert nach:\n%s', fullfile(pfad, datei)), 'Export erfolgreich');
    end

    %% Hilfsfunktionen
    function [melFilter, cf] = entwerfeMelFilterbank(fs, fftSize, anzahlBands, mindestFreq, maximalFreq)
        % Erstellt eine Mel-Filterbank mit angepasstem Frequenzbereich
        
        if nargin < 4
            mindestFreq = 0;
        end
        if nargin < 5
            maximalFreq = fs/2;
        end
        
        % Frequenzgrenzen in Mel umrechnen
        melMin = 2595 * log10(1 + mindestFreq/700);
        melMax = 2595 * log10(1 + maximalFreq/700);
        
        % Gleichmäßige Verteilung im Mel-Bereich
        melPunkte = linspace(melMin, melMax, anzahlBands + 2);
        
        % Zurück in Frequenzbereich umrechnen
        frequenzPunkte = 700*(10.^(melPunkte/2595) - 1);
        
        % Frequenzachsen für FFT-Bins
        binFrequenzen = linspace(0, fs/2, fftSize/2 + 1);
        
        % Filterbank initialisieren
        melFilter = zeros(anzahlBands, fftSize/2 + 1);
        
        % Dreieckige Filter erstellen
        for b = 1:anzahlBands
            links = frequenzPunkte(b);
            mitte = frequenzPunkte(b+1);
            rechts = frequenzPunkte(b+2);
            
            % Aufsteigende Flanke
            steigend = (binFrequenzen >= links & binFrequenzen <= mitte) ./ (mitte - links + eps);
            
            % Abfallende Flanke
            fallend = (binFrequenzen > mitte & binFrequenzen <= rechts) ./ (rechts - mitte + eps);
            
            % Filter kombinieren
            melFilter(b,:) = steigend .* (binFrequenzen <= mitte) + fallend .* (binFrequenzen > mitte);
        end
        
        % Normalisierung (Fläche = 1)
        melFilter = melFilter ./ sum(melFilter, 2);
        cf = frequenzPunkte(2:end-1);
    end

    function [daten, fs, bits] = leseWavDatei(dateiname)
        fid = fopen(dateiname, 'r');
        if fid == -1
            error('Datei konnte nicht geöffnet werden: %s', dateiname);
        end
        
        try
            % RIFF Header lesen
            riff = char(fread(fid, 4, 'char*1')');
            if ~strcmp(riff, 'RIFF')
                error('Keine gültige RIFF-Datei');
            end
            
            % Gesamtgröße überspringen
            fseek(fid, 4, 'cof');
            
            % WAVE Format prüfen
            wave = char(fread(fid, 4, 'char*1')');
            if ~strcmp(wave, 'WAVE')
                error('Keine gültige WAV-Datei');
            end
            
            % fmt Subchunk finden
            gefundenFmt = false;
            while ~gefundenFmt && ~feof(fid)
                subchunkId = char(fread(fid, 4, 'char*1')');
                subchunkGroesse = fread(fid, 1, 'uint32');
                
                if strcmp(subchunkId, 'fmt ')
                    gefundenFmt = true;
                else
                    fseek(fid, subchunkGroesse, 'cof');
                end
            end
            
            if ~gefundenFmt
                error('fmt Subchunk nicht gefunden');
            end
            
            % Audioformat lesen (1 = PCM)
            audioFormat = fread(fid, 1, 'uint16');
            if audioFormat ~= 1
                error('Nur PCM-WAV-Dateien werden unterstützt (Format: %d)', audioFormat);
            end
            
            % Kanäle
            anzahlKanaele = fread(fid, 1, 'uint16');
            
            % Abtastrate
            fs = fread(fid, 1, 'uint32');
            
            % Byte-Rate überspringen
            fseek(fid, 4, 'cof');
            
            % Block-Align überspringen
            fseek(fid, 2, 'cof');
            
            % Bits pro Sample
            bits = fread(fid, 1, 'uint16');
            
            % data Subchunk finden
            gefundenData = false;
            while ~gefundenData && ~feof(fid)
                subchunkId = char(fread(fid, 4, 'char*1')');
                subchunkGroesse = fread(fid, 1, 'uint32');
                
                if strcmp(subchunkId, 'data')
                    gefundenData = true;
                else
                    fseek(fid, subchunkGroesse, 'cof');
                end
            end
            
            if ~gefundenData
                error('data Subchunk nicht gefunden');
            end
            
            % Audiodaten lesen
            bytesProSample = bits/8;
            gesamtSamples = subchunkGroesse / (anzahlKanaele * bytesProSample);
            
            switch bits
                case 8
                    daten = fread(fid, [anzahlKanaele, gesamtSamples], 'uint8')';
                    daten = (double(daten) - 128) / 128;
                case 16
                    daten = fread(fid, [anzahlKanaele, gesamtSamples], 'int16')';
                    daten = double(daten) / 32768;
                case 24
                    error('24-bit WAV wird nicht unterstützt');
                case 32
                    daten = fread(fid, [anzahlKanaele, gesamtSamples], 'int32')';
                    daten = double(daten) / 2147483648 ;
                otherwise
                    error('Nicht unterstützte Bit-Tiefe: %d', bits);
            end
            
        catch ME
            fclose(fid);
            rethrow(ME);
        end
        
        fclose(fid);
    end

    function schreibeWavDatei(dateiname, daten, fs, bitsProSample)
        fid = fopen(dateiname, 'w');
        
        % RIFF Header
        fwrite(fid, 'RIFF', 'char*1');
        dateiGroessePos = ftell(fid);
        fwrite(fid, 0, 'uint32'); % Platzhalter für Dateigröße
        
        % WAVE Format
        fwrite(fid, 'WAVE', 'char*1');
        
        % fmt Subchunk
        fwrite(fid, 'fmt ', 'char*1');
        fwrite(fid, 16, 'uint32'); % Subchunk Größe
        fwrite(fid, 1, 'uint16');  % PCM
        fwrite(fid, size(daten,2), 'uint16'); % Kanäle
        fwrite(fid, fs, 'uint32'); % Abtastrate
        fwrite(fid, fs*size(daten,2)*bitsProSample/8, 'uint32'); % ByteRate
        fwrite(fid, size(daten,2)*bitsProSample/8, 'uint16'); % BlockAlign
        fwrite(fid, bitsProSample, 'uint16');
        
        % data Subchunk
        fwrite(fid, 'data', 'char*1');
        datenGroessePos = ftell(fid);
        fwrite(fid, 0, 'uint32'); % Platzhalter für Datenbereich
        
        % Audiodaten schreiben
        switch bitsProSample
            case 8
                datenZumSchreiben = uint8((daten * 128) + 128);
                fwrite(fid, datenZumSchreiben', 'uint8');
            case 16
                datenZumSchreiben = int16(daten * 32767);
                fwrite(fid, datenZumSchreiben', 'int16');
            case 32
                datenZumSchreiben = int32(daten * 2147483647);
                fwrite(fid, datenZumSchreiben', 'int32');
            otherwise
                fclose(fid);
                error('Nicht unterstützte Bit-Tiefe');
        end
        
        % Dateigrößen aktualisieren
        dateiEndePos = ftell(fid);
        
        % Datenbereich Größe
        fseek(fid, datenGroessePos, 'bof');
        fwrite(fid, dateiEndePos-datenGroessePos-4, 'uint32');
        
        % Gesamtdateigröße
        fseek(fid, dateiGroessePos, 'bof');
        fwrite(fid, dateiEndePos-8, 'uint32');
        
        fclose(fid);
    end

    function aktualisiereParameter(quelle, ~)
        % Aktualisiert die Verarbeitungsparameter
        parameterName = strrep(get(quelle, 'Tag'), 'Eingabe', '');
        neuerWert = str2double(get(quelle, 'String'));
        
        if isnan(neuerWert)
            errordlg('Ungültiger numerischer Wert!', 'Parameterfehler');
            set(quelle, 'String', num2str(audioDaten.Parameter.(parameterName)));
            return;
        end
        
        % Parameter spezifische Validierung
        switch parameterName
            case 'FensterLaenge'
                if neuerWert <= 0 || neuerWert > 1
                    errordlg('Frame-Länge muss zwischen 0 und 1 Sekunden liegen!', 'Parameterfehler');
                    set(quelle, 'String', num2str(audioDaten.Parameter.FensterLaenge));
                    return;
                end
                
            case 'FensterUeberlappung'
                if neuerWert <= 0 || neuerWert >= audioDaten.Parameter.FensterLaenge
                    errordlg('Frame-Überlappung muss kleiner als Frame-Länge sein!', 'Parameterfehler');
                    set(quelle, 'String', num2str(audioDaten.Parameter.FensterUeberlappung));
                    return;
                end
                
            case 'AnzahlFilterbaenke'
                if neuerWert < 10 || neuerWert > 80
                    errordlg('Anzahl Filterbänke muss zwischen 10 und 80 liegen!', 'Parameterfehler');
                    set(quelle, 'String', num2str(audioDaten.Parameter.AnzahlFilterbaenke));
                    return;
                end
                
            case 'MaximalFrequenz'
                if neuerWert <= audioDaten.Parameter.MindestFrequenz || neuerWert > audioDaten.Abtastrate/2
                    errordlg(sprintf('Obere Frequenzgrenze muss zwischen %d und %d Hz liegen!', ...
                          audioDaten.Parameter.MindestFrequenz, audioDaten.Abtastrate/2), 'Parameterfehler');
                    set(quelle, 'String', num2str(audioDaten.Parameter.MaximalFrequenz));
                    return;
                end
                
            case 'Glaettungsfaktor'
                if neuerWert < 0 || neuerWert > 1
                    errordlg('Glättungsfaktor muss zwischen 0 und 1 liegen!', 'Parameterfehler');
                    set(quelle, 'String', num2str(audioDaten.Parameter.Glaettungsfaktor));
                    return;
                end
                
            case 'Lautstaerke'
                if neuerWert < 0 || neuerWert > 1
                    errordlg('Lautstärke muss zwischen 0 und 1 liegen!', 'Parameterfehler');
                    set(quelle, 'String', num2str(audioDaten.Parameter.Lautstaerke));
                    return;
                end
        end
        
        % Parameter aktualisieren
        audioDaten.Parameter.(parameterName) = neuerWert;
        
        % Bei Änderung von Audio-Parametern: Features neu berechnen
        if ~isempty(audioDaten.ModifizierteDaten)
            if any(strcmp(parameterName, {'FensterLaenge', 'FensterUeberlappung', 'AnzahlFilterbaenke', 'MaximalFrequenz'}))
                extrahiereEdgeMLMerkmale();
                fuehre3DAnalyseDurch();
            end
            aktualisiereAlleDarstellungen();
        end
    end

    function automatischeSkalierung()
        maxAmplitude = max([max(abs(audioDaten.OriginalDaten(:))), max(abs(audioDaten.ModifizierteDaten(:)))]);
        audioDaten.YAchsenLimit = [-1.1*maxAmplitude, 1.1*maxAmplitude];
    end
end