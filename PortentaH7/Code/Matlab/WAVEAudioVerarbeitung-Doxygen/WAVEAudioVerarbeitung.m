function WAVEAudioVerarbeitung
    %{
    @file WAVEAudioVerarbeitung.m
    @brief Hauptskript für eine MATLAB-basierte Anwendung zur WAV-Audiodatenverarbeitung.

    @details Diese Anwendung bietet eine grafische Benutzeroberfläche (GUI) zur Durchführung
    verschiedener Operationen an WAV-Audiodateien, einschließlich Laden, Speichern,
    Abspielen, Glätten, sowie klassischer Audioanalysen (Spektrogramm, Mel-Spektrogramm, MFCC)
    und spezialisierter Merkmalsextraktion für Edge Machine Learning (z.B. Edge Impulse).
    Die Anwendung visualisiert die Ergebnisse in verschiedenen Diagrammen.

    @author [Dein Name/Organisation]
    @date 2023-10-26
    @version 1.0
    %}

    % Hauptfigur erstellen
    %{
    @brief Erstellt die Hauptfigur (Fenster) für die Benutzeroberfläche der Anwendung.
    %}
    hauptFigur = figure('Name', 'Komplette WAV-Audioverarbeitung', ...
                       'Position', [100 100 1200 800], ...
                       'NumberTitle', 'off', ...
                       'MenuBar', 'none', ...
                       'ToolBar', 'none');

    % Datenstruktur initialisieren
    %{
    @brief Initialisiert eine Struktur zum Speichern aller relevanten Audiodaten,
    Modifikationen, Analyseergebnisse, Parameter und UI-Achsen-Handles.
    %}
    audioDaten = struct(...
        'OriginalDaten', [], ...    %< @var Originale Audiodaten nach dem Laden.
        'ModifizierteDaten', [], ...%< @var Aktuell bearbeitete Audiodaten.
        'Abtastrate', [], ...       %< @var Abtastrate der Audiodaten (Hz).
        'AnzahlKanaele', 0, ...     %< @var Anzahl der Audiokanäle (1 für Mono, 2 für Stereo).
        'BitsProSample', 0, ...     %< @var Bittiefe der Audiodaten.
        'Dateiname', '', ...        %< @var Dateiname der geladenen WAV-Datei.
        'Dateipfad', '', ...        %< @var Dateipfad der geladenen WAV-Datei.
        'YAchsenLimit', [-1 1], ... %< @var Y-Achsen-Limit für Zeitverlaufsplots zur Normalisierung.
        'Merkmale', struct(), ...   %< @var Struktur zum Speichern von Edge-ML-spezifischen Merkmalen (MFCC, Spektral, Delta, DeltaDelta).
        'Analysen', struct(), ...   %< @var Struktur zum Speichern klassischer Audioanalysen (Spektrogramm, Mel-Spektrogramm, MFCC, 3D-Analyse).
        'AchseZeit', [], ...        %< @var Handle der Achse für den Zeitverlaufsplot.
        'AchseSpektrogramm', [], ...%< @var Handle der Achse für den Spektrogrammplot.
        'AchseMel', [], ...         %< @var Handle der Achse für den Mel-Spektrogrammplot.
        'AchseMFCC', [], ...        %< @var Handle der Achse für den MFCC-Plot.
        'AchseMerkmale', [], ...    %< @var Handle der Achse für den Edge-ML-Merkmalsplot.
        'Achse3D', [], ...          %< @var Handle der Achse für den 3D-Frequenzanalyseplot.
        'Player', [], ...           %< @var Audioplayer-Objekt für modifizierte Audiodaten.
        'PlayerOriginal', [] ...    %< @var Audioplayer-Objekt für originale Audiodaten.
    );

    % Parameter für Edge-ML-Merkmalsextraktion
    %{
    @brief Definiert die Parameter, die für die Merkmalsextraktion relevant sind,
    insbesondere für Algorithmen, die in Edge ML-Plattformen wie Edge Impulse verwendet werden.
    %}
    audioDaten.Parameter = struct(...
        'FensterLaenge', 0.025, ...     %< @var Fensterlänge in Sekunden (25ms, Standard für Sprache).
        'FensterUeberlappung', 0.010, ... %< @var Fensterüberlappung in Sekunden (10ms).
        'AnzahlFilterbaenke', 40, ...    %< @var Anzahl der Mel-Filterbänke.
        'MindestFrequenz', 50, ...       %< @var Untere Frequenzgrenze für die Analyse (Hz).
        'MaximalFrequenz', 4000, ...     %< @var Obere Frequenzgrenze für die Analyse (4kHz, oft für Mikrocontroller).
        'AnzahlZepstral', 13, ...        %< @var Anzahl der zu extrahierenden Zepstralkoeffizienten (für MFCC).
        'DeltaFenster', 2, ...           %< @var Fenstergröße für die Berechnung von Delta-Merkmalen.
        'Glaettungsfaktor', 0.1, ...     %< @var Glättungsfaktor (Alpha) für die exponentielle Glättung (0-1).
        'Lautstaerke', 0.8 ...           %< @var Wiedergabelautstärke (0-1).
    );

    % UI-Elemente erstellen
    %{
    @brief Ruft die Funktion zum Erstellen und Anordnen aller GUI-Elemente auf.
    %}
    erstelleHauptUI(hauptFigur);

    %% UI-Erstellungsfunktionen
    %{
    @defgroup UI_Functions UI-Erstellungsfunktionen
    @brief Enthält Funktionen zur Erstellung und Anordnung der Benutzeroberflächenelemente.
    %}

    %{
    @brief Erstellt die Haupt-Benutzeroberfläche der Anwendung.
    @ingroup UI_Functions
    @param fig Das Handle der Hauptfigur, in der die UI-Elemente platziert werden sollen.
    %}
    function erstelleHauptUI(fig)
        % Steuerungsbereich
        %{
        @brief Panel für Dateiladung, Wiedergabe, Bearbeitung und Parameter.
        %}
        steuerungsPanel = uipanel(fig, 'Position', [0.02 0.75 0.96 0.23], 'Title', 'Steuerung');

        % Dateioperationen
        %{
        @brief Button zum Laden einer WAV-Datei.
        %}
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Datei laden', ...
                 'Position', [20 100 100 30], ...
                 'Callback', @audioLaden);

        %{
        @brief Button zum Speichern der bearbeiteten Audiodaten.
        %}
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Speichern unter', ...
                 'Position', [20 60 100 30], ...
                 'Callback', @audioSpeichern);

        % Abspielsteuerung
        %{
        @brief Button zum Abspielen der originalen Audiodaten.
        %}
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Original abspielen', ...
                 'Position', [140 100 120 30], ...
                 'Callback', @spieleOriginal);

        %{
        @brief Button zum Abspielen der modifizierten Audiodaten.
        %}
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Bearbeitet abspielen', ...
                 'Position', [140 60 120 30], ...
                 'Callback', @spieleModifiziert);

        %{
        @brief Button zum Stoppen der aktuellen Audiowiedergabe.
        %}
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Stopp', ...
                 'Position', [270 100 80 30], ...
                 'Callback', @stoppeWiedergabe);

        %{
        @brief Textlabel für den Lautstärkeregler.
        %}
        uicontrol(steuerungsPanel, 'Style', 'text', ...
                 'String', 'Lautstärke:', ...
                 'Position', [270 70 60 20]);

        %{
        @brief Slider zur Einstellung der Wiedergabelautstärke.
        %}
        uicontrol(steuerungsPanel, 'Style', 'slider', ...
                 'Min', 0, 'Max', 1, 'Value', audioDaten.Parameter.Lautstaerke, ...
                 'Position', [330 70 80 20], ...
                 'Tag', 'lautstaerkeSlider', ...
                 'Callback', @aktualisiereLautstaerke);

        % Bearbeitungstools
        %{
        @brief Textlabel für den Glättungsfaktor.
        %}
        uicontrol(steuerungsPanel, 'Style', 'text', ...
                 'String', 'Glättungsfaktor (0-1):', ...
                 'Position', [430 130 120 20]);

        %{
        @brief Editierfeld zur Eingabe des Glättungsfaktors.
        %}
        uicontrol(steuerungsPanel, 'Style', 'edit', ...
                 'String', num2str(audioDaten.Parameter.Glaettungsfaktor), ...
                 'Position', [550 130 50 20], ...
                 'Tag', 'glaettungsfaktorEingabe', ...
                 'Callback', @aktualisiereParameter);

        %{
        @brief Button zum Anwenden der Glättung auf die Audiodaten.
        %}
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Glätten', ...
                 'Position', [610 100 80 30], ...
                 'Callback', @glaetteAudio);

        %{
        @brief Button zum Zurücksetzen der Audiodaten auf den Originalzustand.
        %}
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Zurücksetzen', ...
                 'Position', [610 60 80 30], ...
                 'Callback', @setzeAudioZurueck);

        % Feature-Export für Edge Impulse
        %{
        @brief Button zum Exportieren der extrahierten Merkmale als CSV-Datei.
        %}
        uicontrol(steuerungsPanel, 'Style', 'pushbutton', ...
                 'String', 'Merkmale exportieren', ...
                 'Position', [710 100 120 30], ...
                 'Callback', @exportiereMerkmale);

        % Parameteranpassung
        %{
        @brief Liste der Parameter, die über die GUI angepasst werden können.
        %}
        parameterListe = {'FensterLaenge', 'Fenster Länge (s):';
                          'FensterUeberlappung', 'Fenster Überlappung (s):';
                          'AnzahlFilterbaenke', 'Anzahl Filterbänke:';
                          'MaximalFrequenz', 'Max Frequenz (Hz):'};

        %{
        @brief Schleife zum Erstellen von Textlabels und Editierfeldern für jeden Parameter.
        %}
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
        %{
        @brief Tab-Gruppe zur Organisation der verschiedenen Analyseplots.
        %}
        tabGruppe = uitabgroup(fig, 'Position', [0.02 0.02 0.96 0.73]);

        % Tabs für verschiedene Analysen
        %{
        @brief Tab für den Zeitverlaufsplot.
        %}
        zeitTab = uitab(tabGruppe, 'Title', 'Zeitverlauf');
        %{
        @brief Achsenhandle für den Zeitverlaufsplot.
        %}
        audioDaten.AchseZeit = axes('Parent', zeitTab, 'Position', [0.1 0.1 0.85 0.8]);

        %{
        @brief Tab für den Spektrogrammplot.
        %}
        spektrogrammTab = uitab(tabGruppe, 'Title', 'Spektrogramm');
        %{
        @brief Achsenhandle für den Spektrogrammplot.
        %}
        audioDaten.AchseSpektrogramm = axes('Parent', spektrogrammTab, 'Position', [0.1 0.1 0.85 0.8]);

        %{
        @brief Tab für den Mel-Spektrogrammplot.
        %}
        melTab = uitab(tabGruppe, 'Title', 'Mel-Spektrogramm');
        %{
        @brief Achsenhandle für den Mel-Spektrogrammplot.
        %}
        audioDaten.AchseMel = axes('Parent', melTab, 'Position', [0.1 0.1 0.85 0.8]);

        %{
        @brief Tab für den MFCC-Plot.
        %}
        mfccTab = uitab(tabGruppe, 'Title', 'MFCC');
        %{
        @brief Achsenhandle für den MFCC-Plot.
        %}
        audioDaten.AchseMFCC = axes('Parent', mfccTab, 'Position', [0.1 0.1 0.85 0.8]);

        %{
        @brief Tab für den Edge ML Merkmalsplot.
        %}
        merkmaleTab = uitab(tabGruppe, 'Title', 'Edge ML Merkmale');
        %{
        @brief Achsenhandle für den Edge ML Merkmalsplot.
        %}
        audioDaten.AchseMerkmale = axes('Parent', merkmaleTab, 'Position', [0.1 0.1 0.85 0.8]);

        %{
        @brief Tab für die 3D-Frequenzanalyse.
        %}
        analyse3DTab = uitab(tabGruppe, 'Title', '3D Frequenzanalyse');
        %{
        @brief Achsenhandle für die 3D-Frequenzanalyse.
        %}
        audioDaten.Achse3D = axes('Parent', analyse3DTab, 'Position', [0.1 0.1 0.85 0.8]);
    end

    %% Audiowiedergabe-Funktionen
    %{
    @defgroup Audio_Playback_Functions Audiowiedergabe-Funktionen
    @brief Enthält Funktionen zur Steuerung der Audiowiedergabe.
    %}

    %{
    @brief Spielt die originalen Audiodaten ab.
    @ingroup Audio_Playback_Functions
    @param ~ Unbenutzter Callback-Quellparameter.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function spieleOriginal(~, ~)
        if isempty(audioDaten.OriginalDaten)
            return;
        end

        stoppeWiedergabe(); %< Stoppt jede laufende Wiedergabe.
        %< @brief Erstellt ein audioplayer-Objekt für die Originaldaten mit eingestellter Lautstärke.
        audioDaten.PlayerOriginal = audioplayer(audioDaten.OriginalDaten * audioDaten.Parameter.Lautstaerke, audioDaten.Abtastrate);
        play(audioDaten.PlayerOriginal); %< Startet die Wiedergabe.
    end

    %{
    @brief Spielt die modifizierten Audiodaten ab.
    @ingroup Audio_Playback_Functions
    @param ~ Unbenutzter Callback-Quellparameter.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function spieleModifiziert(~, ~)
        if isempty(audioDaten.ModifizierteDaten)
            return;
        end

        stoppeWiedergabe(); %< Stoppt jede laufende Wiedergabe.
        %< @brief Erstellt ein audioplayer-Objekt für die modifizierten Daten mit eingestellter Lautstärke.
        audioDaten.Player = audioplayer(audioDaten.ModifizierteDaten * audioDaten.Parameter.Lautstaerke, audioDaten.Abtastrate);
        play(audioDaten.Player); %< Startet die Wiedergabe.
    end

    %{
    @brief Stoppt jede aktive Audiowiedergabe (original oder modifiziert).
    @ingroup Audio_Playback_Functions
    @param ~ Unbenutzter Callback-Quellparameter.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function stoppeWiedergabe(~, ~)
        if ~isempty(audioDaten.Player) && isplaying(audioDaten.Player)
            stop(audioDaten.Player); %< Stoppt den Player für modifizierte Daten.
        end
        if ~isempty(audioDaten.PlayerOriginal) && isplaying(audioDaten.PlayerOriginal)
            stop(audioDaten.PlayerOriginal); %< Stoppt den Player für Originaldaten.
        end
    end

    %{
    @brief Aktualisiert die Wiedergabelautstärke und startet die Wiedergabe neu, falls aktiv.
    @ingroup Audio_Playback_Functions
    @param quelle Das UI-Kontrollelement (Slider), das den Callback ausgelöst hat.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function aktualisiereLautstaerke(quelle, ~)
        audioDaten.Parameter.Lautstaerke = get(quelle, 'Value'); %< Liest den neuen Lautstärkewert vom Slider.

        %< @brief Startet den modifizierten Player neu mit der neuen Lautstärke.
        if ~isempty(audioDaten.Player) && isplaying(audioDaten.Player)
            stop(audioDaten.Player);
            audioDaten.Player = audioplayer(audioDaten.ModifizierteDaten * audioDaten.Parameter.Lautstaerke, audioDaten.Abtastrate);
            play(audioDaten.Player);
        end

        %< @brief Startet den originalen Player neu mit der neuen Lautstärke.
        if ~isempty(audioDaten.PlayerOriginal) && isplaying(audioDaten.PlayerOriginal)
            stop(audioDaten.PlayerOriginal);
            audioDaten.PlayerOriginal = audioplayer(audioDaten.OriginalDaten * audioDaten.Parameter.Lautstaerke, audioDaten.Abtastrate);
            play(audioDaten.PlayerOriginal);
        end
    end

    %% Kernfunktionen
    %{
    @defgroup Core_Functions Kernfunktionen
    @brief Beinhaltet die Hauptlogik zum Laden, Speichern und Bearbeiten von Audiodaten.
    %}

    %{
    @brief Lädt eine WAV-Datei, verarbeitet sie (Mono-Konvertierung, Normalisierung)
    und führt initiale Analysen durch.
    @ingroup Core_Functions
    @param ~ Unbenutzter Callback-Quellparameter.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function audioLaden(~, ~)
        %< @brief Öffnet einen Dialog zur Auswahl einer WAV-Datei.
        [datei, pfad] = uigetfile({'*.wav;*.WAV', 'WAV-Audiodateien (*.wav, *.WAV)'}, 'WAV-Datei auswählen');
        if isequal(datei, 0)
            return; %< Benutzer hat den Vorgang abgebrochen.
        end

        try
            %< @brief Liest die WAV-Datei mit einer benutzerdefinierten Funktion.
            [daten, abtastrate, bits] = leseWavDatei(fullfile(pfad, datei));

            if isempty(daten)
                error('Die Datei enthält keine Audiodaten');
            end

            if abtastrate <= 0
                error('Ungültige Abtastrate: %f Hz', abtastrate);
            end

            % Mono-Konvertierung und Normalisierung
            %{
            @brief Konvertiert Stereo-Daten zu Mono (durch Mittelwertbildung) und normalisiert die Amplitude.
            %}
            if size(daten, 2) == 2
                daten = mean(daten, 2); %< Mittelwert der Kanäle für Mono.
                audioDaten.AnzahlKanaele = 2;
            else
                audioDaten.AnzahlKanaele = 1;
            end

            daten = daten/max(abs(daten(:))); %< Normalisierung auf [-1, 1].

            % Daten speichern
            %{
            @brief Speichert die geladenen und vorverarbeiteten Audiodaten in der globalen Struktur.
            %}
            audioDaten.OriginalDaten = daten;
            audioDaten.ModifizierteDaten = daten; %< Modifizierte Daten sind initial gleich den Originaldaten.
            audioDaten.Abtastrate = abtastrate;
            audioDaten.BitsProSample = bits;
            audioDaten.Dateiname = datei;
            audioDaten.Dateipfad = pfad;

            % Automatische Skalierung der Y-Achse für Zeitverlaufsplots.
            automatischeSkalierung();

            % Analysen durchführen
            %{
            @brief Führt klassische und Edge ML-spezifische Audioanalysen durch.
            %}
            fuehreKlassischeAnalysenDurch();
            extrahiereEdgeMLMerkmale();
            fuehre3DAnalyseDurch();

            % Plots aktualisieren
            %{
            @brief Aktualisiert alle Darstellungen in der GUI.
            %}
            aktualisiereAlleDarstellungen();

            % Konsolenausgabe der Ladeinformationen.
            disp(['Erfolgreich geladen: ' fullfile(pfad, datei)]);
            disp(['Abtastrate: ' num2str(abtastrate) ' Hz']);
            disp(['Bit-Tiefe: ' num2str(bits) ' bit']);
            disp(['Kanäle: ' num2str(audioDaten.AnzahlKanaele)]);
            disp(['Dauer: ' num2str(length(daten)/abtastrate) ' Sekunden']);

        catch ME
            % Fehlerbehandlung bei Ladefehlern.
            errordlg(sprintf('Fehler beim Laden:\\n%s', ME.message), 'Dateifehler');
            disp(['FEHLER: ' ME.message]);
            %< Zeigt den Stack-Trace des Fehlers an.
            for k = 1:length(ME.stack)
                disp(['  in ' ME.stack(k).name ' (Zeile ' num2str(ME.stack(k).line) ')']);
            end
        end
    end

    %{
    @brief Speichert die aktuell modifizierten Audiodaten in einer WAV-Datei.
    @ingroup Core_Functions
    @param ~ Unbenutzter Callback-Quellparameter.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function audioSpeichern(~, ~)
        if isempty(audioDaten.ModifizierteDaten)
            errordlg('Keine Audiodaten zum Speichern vorhanden!', 'Speicherfehler');
            return;
        end

        %< @brief Öffnet einen Dialog zum Speichern der Datei.
        [datei, pfad] = uiputfile({'*.wav', 'WAV-Dateien (*.wav)'}, ...
                                'Audio speichern unter', ...
                                [audioDaten.Dateiname(1:end-4) '_modified.wav']); %< Vorschlag für Dateinamen.
        if isequal(datei, 0)
            disp('Speichern abgebrochen');
            return;
        end

        try
            %< @brief Schreibt die WAV-Datei mit einer benutzerdefinierten Funktion.
            schreibeWavDatei(fullfile(pfad, datei), audioDaten.ModifizierteDaten, audioDaten.Abtastrate, audioDaten.BitsProSample);
            msgbox(sprintf('Audio erfolgreich gespeichert als:\\n%s', fullfile(pfad, datei)), 'Speichern erfolgreich');
        catch ME
            % Fehlerbehandlung bei Speicherfehlern.
            errordlg(sprintf('Fehler beim Speichern:\\n%s', ME.message), 'Speicherfehler');
        end
    end

    %{
    @brief Setzt die modifizierten Audiodaten auf den Zustand der Originaldaten zurück
    und aktualisiert alle Analysen und Darstellungen.
    @ingroup Core_Functions
    @param ~ Unbenutzter Callback-Quellparameter.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function setzeAudioZurueck(~, ~)
        if isempty(audioDaten.OriginalDaten)
            return;
        end

        audioDaten.ModifizierteDaten = audioDaten.OriginalDaten; %< Setzt die Daten zurück.

        % Analysen neu durchführen, da die Daten geändert wurden.
        fuehreKlassischeAnalysenDurch();
        extrahiereEdgeMLMerkmale();
        fuehre3DAnalyseDurch();

        % Plots aktualisieren.
        aktualisiereAlleDarstellungen();
    end

    %{
    @brief Führt klassische Audioanalysen wie Spektrogramm, Mel-Spektrogramm und MFCC durch.
    @ingroup Core_Functions
    %}
    function fuehreKlassischeAnalysenDurch()
        % Zeitbereichsanalyse
        audioDaten.Analysen.Zeitverlauf = audioDaten.ModifizierteDaten;

        % Spektrogramm
        %{
        @brief Berechnet das Spektrogramm der modifizierten Audiodaten.
        %}
        [audioDaten.Analysen.Spektrogramm, audioDaten.Analysen.Frequenzen, audioDaten.Analysen.Zeitpunkte] = ...
            berechneSpektrogramm(audioDaten.ModifizierteDaten, audioDaten.Abtastrate);

        % Mel-Spektrogramm
        %{
        @brief Berechnet das Mel-Spektrogramm der modifizierten Audiodaten.
        %}
        audioDaten.Analysen.MelSpektrogramm = ...
            berechneMelSpektrogramm(audioDaten.ModifizierteDaten, audioDaten.Abtastrate);

        % MFCC (klassisch)
        %{
        @brief Berechnet die Mel-Frequenz-Kepstrum-Koeffizienten.
        %}
        audioDaten.Analysen.MFCC = ...
            berechneMFCC(audioDaten.ModifizierteDaten, audioDaten.Abtastrate);
    end

    %{
    @brief Führt eine 3D-Frequenzanalyse basierend auf dem Spektrogramm durch.
    @ingroup Core_Functions
    %}
    function fuehre3DAnalyseDurch()
        % Alternative 3D-Analyse ohne Wavelet Toolbox
        if isempty(audioDaten.ModifizierteDaten)
            return;
        end

        % Parameter für die FFT-basierte Analyse
        fensterGroesse = 1024;  %< @var Größe des Analysefensters in Samples.
        ueberlappung = 512;     %< @var Überlappung der Fenster in Samples.
        nfft = 4096;            %< @var Anzahl der FFT-Punkte.

        % Spektrogramm mit höherer Frequenzauflösung berechnen
        [S, F, T] = spectrogram(audioDaten.ModifizierteDaten, fensterGroesse, ueberlappung, nfft, audioDaten.Abtastrate);

        % Nur den interessanten Frequenzbereich behalten
        %{
        @brief Filtert Frequenzen außerhalb des definierten Bereichs.
        %}
        frequenzIndizes = F >= audioDaten.Parameter.MindestFrequenz & F <= audioDaten.Parameter.MaximalFrequenz;
        F = F(frequenzIndizes);
        S = abs(S(frequenzIndizes,:)); %< Betrag des Spektrums.

        % Für 3D-Plot vorbereiten
        [X, Y] = meshgrid(T, F); %< Erstellt ein Gitter für den 3D-Plot.
        Z = 20*log10(S + eps);   %< Konvertiert das Spektrum in dB-Skala.

        % Ergebnisse speichern
        audioDaten.Analysen.Wavelet3D.X = X;
        audioDaten.Analysen.Wavelet3D.Y = Y;
        audioDaten.Analysen.Wavelet3D.Z = Z;
    end

    %{
    @brief Extrahiert Edge ML-spezifische Merkmale (MFCC, Spektral, Delta, DeltaDelta)
    aus den Audiodaten, ähnlich der Implementierung in Edge Impulse.
    @ingroup Core_Functions
    %}
    function extrahiereEdgeMLMerkmale()
        % Parameter
        %{
        @brief Berechnet Fenstergröße und Fensterschritt in Samples.
        %}
        fensterGroesse = round(audioDaten.Parameter.FensterLaenge * audioDaten.Abtastrate);
        fensterSchritt = round((audioDaten.Parameter.FensterLaenge - audioDaten.Parameter.FensterUeberlappung) * audioDaten.Abtastrate);

        % Framing des Signals (wie auf Arduino)
        %{
        @brief Teilt das Audiosignal in überlappende Frames.
        %}
        frames = buffer(audioDaten.ModifizierteDaten, fensterGroesse, fensterGroesse-fensterSchritt, 'nodelay');

        % Berechne Features für jeden Frame (ähnlich wie Edge Impulse)
        anzahlFrames = size(frames, 2); %< Anzahl der erzeugten Frames.
        mfccMerkmale = zeros(audioDaten.Parameter.AnzahlZepstral, anzahlFrames); %< Speicher für MFCCs.
        spektraleMerkmale = zeros(5, anzahlFrames); %< Speicher für spektrale Merkmale.

        for i = 1:anzahlFrames
            frame = frames(:,i); %< Aktuellen Frame extrahieren.

            % 1. Vorverarbeitung: DC-Offset entfernen
            frame = frame - mean(frame);

            % 2. Fensterung (Hamming Window)
            fenster = hamming(length(frame)); %< Hamming-Fenster anwenden.
            frame = frame .* fenster;

            % 3. FFT berechnen
            nfft = 2^nextpow2(length(frame)); %< Nächste Zweierpotenz für FFT-Größe.
            fftFrame = fft(frame, nfft);
            leistungsspektrum = abs(fftFrame(1:nfft/2+1)).^2; %< Leistungsspektrum.
            frequenzAchse = (0:nfft/2)*audioDaten.Abtastrate/nfft; %< Frequenzachse.

            % 4. MFCC berechnen (lightweight Version für Mikrocontroller)
            mfccMerkmale(:,i) = berechneLeichtgewichtMFCC(leistungsspektrum, frequenzAchse);

            % 5. Zusätzliche spektrale Features (wie in Edge Impulse)
            spektraleMerkmale(:,i) = berechneSpektraleMerkmale(leistungsspektrum, frequenzAchse);
        end

        % Delta-Features berechnen (Änderung der Features über Zeit)
        deltaMerkmale = berechneDeltaMerkmale(mfccMerkmale, audioDaten.Parameter.DeltaFenster);
        deltaDeltaMerkmale = berechneDeltaMerkmale(deltaMerkmale, audioDaten.Parameter.DeltaFenster);

        % Alle Features zusammenführen
        %{
        @brief Kombiniert alle extrahierten Merkmale in einer einzigen Matrix.
        %}
        audioDaten.Merkmale.MFCC = mfccMerkmale;
        audioDaten.Merkmale.Spektral = spektraleMerkmale;
        audioDaten.Merkmale.Delta = deltaMerkmale;
        audioDaten.Merkmale.DeltaDelta = deltaDeltaMerkmale;
        audioDaten.Merkmale.Kombiniert = [mfccMerkmale; spektraleMerkmale; deltaMerkmale; deltaDeltaMerkmale];

        % Zeitachse für Features
        audioDaten.Merkmale.Zeit = (0:anzahlFrames-1) * fensterSchritt/audioDaten.Abtastrate + fensterGroesse/(2*audioDaten.Abtastrate);
    end

    %{
    @brief Berechnet Lightweight MFCCs (Mel-Frequenz-Kepstrum-Koeffizienten)
    optimiert für Mikrocontroller-Anwendungen.
    @ingroup Core_Functions
    @param leistungsspektrum Das Leistungsspektrum eines Audioframes.
    @param frequenzAchse Die Frequenzachse entsprechend dem Leistungsspektrum.
    @return mfcc Die berechneten MFCC-Koeffizienten.
    %}
    function mfcc = berechneLeichtgewichtMFCC(leistungsspektrum, frequenzAchse)
        % 1. Mel-Filterbank anwenden
        %{
        @brief Erstellt und wendet eine Mel-Filterbank auf das Leistungsspektrum an.
        %}
        melFilter = entwerfeMelFilterbank(audioDaten.Abtastrate, length(leistungsspektrum)*2-2, ...
                    audioDaten.Parameter.AnzahlFilterbaenke, audioDaten.Parameter.MindestFrequenz, audioDaten.Parameter.MaximalFrequenz);
        melEnergie = melFilter * leistungsspektrum;

        % 2. Logarithmieren
        %{
        @brief Wendet den Logarithmus auf die Mel-Energien an, um Dynamikumfang zu reduzieren.
        %}
        logMelEnergie = log(melEnergie + eps);

        % 3. DCT anwenden (nur erste Koeffizienten)
        %{
        @brief Führt eine diskrete Kosinustransformation (DCT) durch und wählt die ersten Koeffizienten.
        %}
        mfcc = dct(logMelEnergie);
        mfcc = mfcc(1:audioDaten.Parameter.AnzahlZepstral);
    end

    %{
    @brief Berechnet zusätzliche spektrale Merkmale wie Gesamtenergie, Spektrales Zentrum,
    Spektrale Breite, Spektraler Fluss und Spektrale Entropie, ähnlich wie in Edge Impulse.
    @ingroup Core_Functions
    @param leistungsspektrum Das Leistungsspektrum eines Audioframes.
    @param frequenzAchse Die Frequenzachse des Leistungsspektrums.
    @return merkmale Ein Vektor mit den berechneten spektralen Merkmalen.
    %}
    function merkmale = berechneSpektraleMerkmale(leistungsspektrum, frequenzAchse)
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
        persistent vorherigesSpektrum; %< @var Speichert das Spektrum des vorherigen Frames.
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

    %{
    @brief Berechnet Delta-Merkmale (Änderung über Zeit) für eine gegebene Matrix von Merkmalen.
    @ingroup Core_Functions
    @param merkmale Die Eingabematrix der Merkmale (Merkmal x Zeit).
    @param fenster Die Fenstergröße für die Delta-Berechnung.
    @return delta Die Matrix der Delta-Merkmale.
    %}
    function delta = berechneDeltaMerkmale(merkmale, fenster)
        [anzahlMerkmale, anzahlFrames] = size(merkmale);
        delta = zeros(anzahlMerkmale, anzahlFrames);

        %< @brief Berechnet die Steigung (Delta) für jeden Zeitpunkt basierend auf einem Fenster.
        for t = 1:anzahlFrames
            startIndex = max(1, t - fenster);
            endeIndex = min(anzahlFrames, t + fenster);

            % Numerische Ableitung (lineare Regression über das Fenster)
            idx = (startIndex:endeIndex) - t; %< Relative Indizes zum aktuellen Zeitpunkt.
            frameMerkmale = merkmale(:,startIndex:endeIndex);

            %< @brief Berechnung des Zählers: Summe(idx * Merkmalswert)
            zaehler = sum(idx .* frameMerkmale, 2);
            %< @brief Berechnung des Nenners: Summe(idx^2)
            nenner = sum(idx.^2);

            % Vermeidung von Division durch Null
            if nenner == 0
                delta(:,t) = 0;
            else
                delta(:,t) = zaehler / nenner;
            end
        end
    end

    %{
    @brief Glättet die Audiodaten unter Verwendung eines exponentiellen Glättungsfaktors.
    @ingroup Core_Functions
    @param ~ Unbenutzter Callback-Quellparameter.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function glaetteAudio(~, ~)
        if isempty(audioDaten.ModifizierteDaten), return; end

        alpha = audioDaten.Parameter.Glaettungsfaktor;
        if isnan(alpha) || alpha < 0 || alpha > 1
            errordlg('Ungültiger Glättungsfaktor (0-1)!');
            return;
        end

        [anzahlSamples, anzahlKanaele] = size(audioDaten.ModifizierteDaten);
        geglaettet = zeros(anzahlSamples, anzahlKanaele);
        geglaettet(1,:) = audioDaten.ModifizierteDaten(1,:); %< Ersten Sample übernehmen.

        %< @brief Anwenden der exponentiellen Glättung.
        for i = 2:anzahlSamples
            geglaettet(i,:) = alpha * audioDaten.ModifizierteDaten(i,:) + (1-alpha) * geglaettet(i-1,:);
        end

        audioDaten.ModifizierteDaten = geglaettet; %< Aktualisiert die modifizierten Daten.

        % Analysen und Plots aktualisieren nach der Glättung.
        fuehreKlassischeAnalysenDurch();
        extrahiereEdgeMLMerkmale();
        fuehre3DAnalyseDurch();
        aktualisiereAlleDarstellungen();
    end

    %{
    @brief Aktualisiert alle Plots in den verschiedenen Analyse-Tabs.
    @ingroup Core_Functions
    %}
    function aktualisiereAlleDarstellungen()
        %< @brief Zeitverlauf plotten.
        darstelleZeitverlauf();

        %< @brief Spektrogramm plotten.
        darstelleSpektrogramm();

        %< @brief Mel-Spektrogramm plotten.
        darstelleMelSpektrogramm();

        %< @brief MFCC (klassisch) plotten.
        darstelleMFCC();

        %< @brief Edge ML Features plotten.
        darstelleMerkmale();

        %< @brief 3D Frequenzanalyse plotten.
        darstelle3DAnalyse();
    end

    %% Klassische Analysefunktionen
    %{
    @defgroup Classic_Analysis_Functions Klassische Analysefunktionen
    @brief Funktionen zur Durchführung traditioneller Audioanalysen.
    %}

    %{
    @brief Berechnet das Spektrogramm eines Audiosignals.
    @ingroup Classic_Analysis_Functions
    @param daten Das Eingabe-Audiosignal.
    @param fs Die Abtastrate des Audiosignals.
    @return S Die Spektrogramm-Matrix (in dB).
    @return F Der Frequenzvektor des Spektrogramms.
    @return T Der Zeitvektor des Spektrogramms.
    %}
    function [S, F, T] = berechneSpektrogramm(daten, fs)
        fenster = hamming(1024); %< Hamming-Fenster der Länge 1024.
        nfft = 1024;             %< FFT-Größe.
        ueberlappung = 512;      %< Fensterüberlappung.

        % Eigenimplementierung der STFT (Short-Time Fourier Transform).
        [S, F, T] = meineSTFT(daten, fs, fenster, ueberlappung, nfft);
        S = 20*log10(abs(S) + eps); %< Konvertiert Amplituden in dB-Skala.
    end

    %{
    @brief Berechnet das Mel-Spektrogramm eines Audiosignals.
    @ingroup Classic_Analysis_Functions
    @param daten Das Eingabe-Audiosignal.
    @param fs Die Abtastrate des Audiosignals.
    @return melSpec Das Mel-Spektrogramm (in dB).
    %}
    function melSpec = berechneMelSpektrogramm(daten, fs)
        anzahlBands = 40; %< Anzahl der Mel-Filterbänke.
        %< @brief Erstellt die Mel-Filterbank.
        [melFilter, ~] = entwerfeMelFilterbank(fs, 1024, anzahlBands);

        % Anwendung der Filterbank
        [S, ~, ~] = meineSTFT(daten, fs, hamming(1024), 512, 1024);
        melSpec = melFilter * abs(S); %< Multipliziert das Spektrum mit der Filterbank.
        melSpec = 20*log10(melSpec + eps); %< Konvertiert in dB-Skala.
    end

    %{
    @brief Berechnet die Mel-Frequenz-Kepstrum-Koeffizienten (MFCCs) eines Audiosignals.
    @ingroup Classic_Analysis_Functions
    @param daten Das Eingabe-Audiosignal.
    @param fs Die Abtastrate des Audiosignals.
    @return mfcc Die Matrix der MFCC-Koeffizienten.
    %}
    function mfcc = berechneMFCC(daten, fs)
        %< @brief Berechnet das Mel-Spektrogramm als Zwischenschritt.
        melSpec = berechneMelSpektrogramm(daten, fs);
        mfcc = dct(log(melSpec + eps))'; %< Wendet DCT auf den Logarithmus der Mel-Energien an.
        mfcc = mfcc(:,1:13); %< Nimmt die ersten 13 Koeffizienten.
    end

    %% Eigene STFT Implementierung
    %{
    @defgroup Custom_STFT_Implementation Eigene STFT Implementierung
    @brief Bietet eine benutzerdefinierte Implementierung der Kurzzeit-Fourier-Transformation (STFT).
    %}

    %{
    @brief Eigene Implementierung der Kurzzeit-Fourier-Transformation (STFT).
    @ingroup Custom_STFT_Implementation
    @param x Das Eingabe-Audiosignal.
    @param fs Die Abtastrate des Signals.
    @param fenster Das Fenster, das auf jeden Frame angewendet wird.
    @param ueberlappung Die Anzahl der überlappenden Samples zwischen Frames.
    @param nfft Die Anzahl der FFT-Punkte.
    @return S Die komplexen STFT-Ergebnisse.
    @return F Der Vektor der Frequenzen.
    @return T Der Vektor der Zeitpunkte.
    %}
    function [S, F, T] = meineSTFT(x, fs, fenster, ueberlappung, nfft)
        fenster = fenster(:); %< Sicherstellen, dass das Fenster ein Spaltenvektor ist.
        fensterLaenge = length(fenster);
        schritt = fensterLaenge - ueberlappung; %< Schrittgröße zwischen den Frames.

        % Framing
        %{
        @brief Teilt das Signal in überlappende Frames und wendet das Fenster an.
        %}
        frames = buffer(x, fensterLaenge, ueberlappung, 'nodelay');
        frames = frames .* fenster;

        % FFT
        %{
        @brief Berechnet die Fast Fourier Transformation für jeden Frame.
        %}
        S = fft(frames, nfft);
        S = S(1:nfft/2+1, :); %< Nur die erste Hälfte des Spektrums ist relevant.

        % Frequenz- und Zeitachsen
        %{
        @brief Generiert die Frequenz- und Zeitachsen für das Spektrogramm.
        %}
        F = linspace(0, fs/2, nfft/2+1);
        T = (0:size(S,2)-1) * schritt / fs;
    end

    %% Plotfunktionen
    %{
    @defgroup Plot_Functions Plotfunktionen
    @brief Funktionen zur Darstellung der verschiedenen Audioanalysen.
    %}

    %{
    @brief Stellt den Zeitverlauf der modifizierten Audiodaten dar.
    @ingroup Plot_Functions
    %}
    function darstelleZeitverlauf()
        cla(audioDaten.AchseZeit); %< Löscht den Inhalt der Achse.
        zeit = (0:length(audioDaten.ModifizierteDaten)-1)/audioDaten.Abtastrate; %< Berechnet die Zeitachse.
        plot(audioDaten.AchseZeit, zeit, audioDaten.ModifizierteDaten); %< Plottet den Zeitverlauf.
        title(audioDaten.AchseZeit, 'Zeitverlauf');
        xlabel(audioDaten.AchseZeit, 'Zeit [s]');
        ylabel(audioDaten.AchseZeit, 'Amplitude');
        grid(audioDaten.AchseZeit, 'on');
        xlim(audioDaten.AchseZeit, [0 zeit(end)]);
        ylim(audioDaten.AchseZeit, audioDaten.YAchsenLimit); %< Setzt das Y-Achsenlimit.
    end

    %{
    @brief Stellt das Spektrogramm der Audiodaten dar.
    @ingroup Plot_Functions
    %}
    function darstelleSpektrogramm()
        cla(audioDaten.AchseSpektrogramm); %< Löscht den Inhalt der Achse.
        imagesc(audioDaten.AchseSpektrogramm, audioDaten.Analysen.Zeitpunkte, audioDaten.Analysen.Frequenzen, real(audioDaten.Analysen.Spektrogramm));
        axis(audioDaten.AchseSpektrogramm, 'xy'); %< Setzt die Y-Achse in die richtige Richtung.
        colorbar(audioDaten.AchseSpektrogramm); %< Fügt eine Farbleiste hinzu.
        title(audioDaten.AchseSpektrogramm, 'Spektrogramm (dB)');
        xlabel(audioDaten.AchseSpektrogramm, 'Zeit [s]');
        ylabel(audioDaten.AchseSpektrogramm, 'Frequenz [Hz]');
        colormap(audioDaten.AchseSpektrogramm, 'jet'); %< Setzt die Farbkarte.
    end

    %{
    @brief Stellt das Mel-Spektrogramm der Audiodaten dar.
    @ingroup Plot_Functions
    %}
    function darstelleMelSpektrogramm()
        cla(audioDaten.AchseMel); %< Löscht den Inhalt der Achse.
        imagesc(audioDaten.AchseMel, audioDaten.Analysen.Zeitpunkte, 1:size(audioDaten.Analysen.MelSpektrogramm,1), real(audioDaten.Analysen.MelSpektrogramm));
        axis(audioDaten.AchseMel, 'xy');
        colorbar(audioDaten.AchseMel);
        title(audioDaten.AchseMel, 'Mel-Spektrogramm (dB)');
        xlabel(audioDaten.AchseMel, 'Zeit [s]');
        ylabel(audioDaten.AchseMel, 'Mel-Band');
        colormap(audioDaten.AchseMel, 'jet');
    end

    %{
    @brief Stellt die MFCC-Koeffizienten der Audiodaten dar.
    @ingroup Plot_Functions
    %}
    function darstelleMFCC()
        cla(audioDaten.AchseMFCC); %< Löscht den Inhalt der Achse.
        imagesc(audioDaten.AchseMFCC, audioDaten.Analysen.Zeitpunkte, 1:13, real(audioDaten.Analysen.MFCC'));
        axis(audioDaten.AchseMFCC, 'xy');
        colorbar(audioDaten.AchseMFCC);
        title(audioDaten.AchseMFCC, 'MFCC-Koeffizienten');
        xlabel(audioDaten.AchseMFCC, 'Zeit [s]');
        ylabel(audioDaten.AchseMFCC, 'MFCC-Koeffizient');
        colormap(audioDaten.AchseMFCC, 'jet');
    end

    %{
    @brief Stellt ausgewählte Edge ML-Merkmale über die Zeit dar.
    @ingroup Plot_Functions
    %}
    function darstelleMerkmale()
        cla(audioDaten.AchseMerkmale); %< Löscht den Inhalt der Achse.

        % Wichtige Features auswählen, die geplottet werden sollen.
        merkmaleZumPlotten = [audioDaten.Merkmale.MFCC(1:3,:);  %< Erste 3 MFCCs
                       audioDaten.Merkmale.Spektral(1:2,:); %< Energie und Spectral Centroid
                       audioDaten.Merkmale.Delta(1,:)];     %< Erste Delta MFCC

        % Feature-Namen für Legende.
        merkmalNamen = {'MFCC1', 'MFCC2', 'MFCC3', 'Energie', 'Spektrales Zentrum', 'Delta MFCC1'};

        % Normalisierung für bessere Darstellung (Z-Score Normalisierung).
        normalisierteMerkmale = zeros(size(merkmaleZumPlotten));
        for i = 1:size(merkmaleZumPlotten,1)
            normalisierteMerkmale(i,:) = (merkmaleZumPlotten(i,:) - mean(merkmaleZumPlotten(i,:))) / std(merkmaleZumPlotten(i,:)+eps);
        end

        % Features plotten.
        hold(audioDaten.AchseMerkmale, 'on'); %< Behält aktuelle Plots bei.
        farben = lines(size(normalisierteMerkmale,1)); %< Generiert Farben für die Plots.
        for i = 1:size(normalisierteMerkmale,1)
            plot(audioDaten.AchseMerkmale, audioDaten.Merkmale.Zeit, normalisierteMerkmale(i,:), ...
                'Color', farben(i,:), 'LineWidth', 1.5, 'DisplayName', merkmalNamen{i});
        end
        hold(audioDaten.AchseMerkmale, 'off'); %< Beendet das Beibehalten von Plots.

        title(audioDaten.AchseMerkmale, 'Edge ML Merkmale (normalisiert)');
        xlabel(audioDaten.AchseMerkmale, 'Zeit [s]');
        ylabel(audioDaten.AchseMerkmale, 'Normalisierter Wert');
        grid(audioDaten.AchseMerkmale, 'on');
        legend(audioDaten.AchseMerkmale, 'show'); %< Zeigt die Legende an.
        xlim(audioDaten.AchseMerkmale, [0 audioDaten.Merkmale.Zeit(end)]);
    end

    %{
    @brief Stellt die 3D-Frequenzanalyse (Wavelet-Transformation) dar.
    @ingroup Plot_Functions
    %}
    function darstelle3DAnalyse()
        cla(audioDaten.Achse3D); %< Löscht den Inhalt der Achse.

        if isempty(audioDaten.Analysen.Wavelet3D)
            return;
        end

        % 3D-Oberflächenplot der Wavelet-Transformation.
        surf(audioDaten.Achse3D, audioDaten.Analysen.Wavelet3D.X, audioDaten.Analysen.Wavelet3D.Y, audioDaten.Analysen.Wavelet3D.Z, ...
            'EdgeColor', 'none'); %< Ohne Kantenlinien für glattere Oberfläche.

        view(audioDaten.Achse3D, 45, 30); %< Setzt den Blickwinkel.
        axis(audioDaten.Achse3D, 'tight'); %< Passt die Achsengrenzen eng an die Daten an.
        colormap(audioDaten.Achse3D, 'jet');
        colorbar(audioDaten.Achse3D);

        title(audioDaten.Achse3D, '3D Frequenzanalyse (Spektrogramm-basiert)'); %< Angepasst auf Spektrogramm-basiert.
        xlabel(audioDaten.Achse3D, 'Zeit [s]');
        ylabel(audioDaten.Achse3D, 'Frequenz [Hz]');
        zlabel(audioDaten.Achse3D, 'Amplitude [dB]');

        % Log-Skala für Frequenzachse.
        set(audioDaten.Achse3D, 'YScale', 'log');
        yticks = [50 100 200 500 1000 2000 4000]; %< Benutzerdefinierte Ticks für Log-Skala.
        set(audioDaten.Achse3D, 'YTick', yticks);
        set(audioDaten.Achse3D, 'YTickLabel', arrayfun(@num2str, yticks, 'UniformOutput', false));
    end

    %% Exportfunktionen
    %{
    @defgroup Export_Functions Exportfunktionen
    @brief Funktionen zum Exportieren von Daten.
    %}

    %{
    @brief Exportiert die extrahierten Edge ML-Merkmale als CSV-Datei.
    @ingroup Export_Functions
    @param ~ Unbenutzter Callback-Quellparameter.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function exportiereMerkmale(~, ~)
        if isempty(audioDaten.Merkmale)
            errordlg('Keine Merkmale zum Exportieren vorhanden!', 'Exportfehler');
            return;
        end

        %< @brief Dateinamen vorschlagen basierend auf dem Originaldateinamen.
        [~,name] = fileparts(audioDaten.Dateiname);
        standardName = [name '_merkmale.csv'];

        % Speicherort auswählen.
        [datei, pfad] = uiputfile('*.csv', 'Merkmale speichern als', standardName);
        if isequal(datei, 0)
            disp('Feature-Export abgebrochen');
            return;
        end

        % Features in Tabelle umwandeln für einfachen CSV-Export.
        merkmalTabelle = array2table(audioDaten.Merkmale.Kombiniert');

        % Spaltennamen generieren.
        spaltenNamen = {};

        % MFCCs Spaltennamen.
        for i = 1:size(audioDaten.Merkmale.MFCC,1)
            spaltenNamen{end+1} = sprintf('mfcc_%d', i);
        end

        % Spektrale Features Spaltennamen.
        spektraleNamen = {'energie', 'spektrales_zentrum', 'spektrale_breite', 'spektraler_fluss', 'spektrale_entropie'};
        for i = 1:length(spektraleNamen)
            spaltenNamen{end+1} = spektraleNamen{i};
        end

        % Delta Features Spaltennamen.
        for i = 1:size(audioDaten.Merkmale.Delta,1)
            spaltenNamen{end+1} = sprintf('delta_mfcc_%d', i);
        end

        % Delta-Delta Features Spaltennamen.
        for i = 1:size(audioDaten.Merkmale.DeltaDelta,1)
            spaltenNamen{end+1} = sprintf('delta_delta_mfcc_%d', i);
        end

        % Spaltennamen zuweisen.
        merkmalTabelle.Properties.VariableNames = spaltenNamen;

        % Zeitstempel als zusätzliche Spalte hinzufügen.
        merkmalTabelle.zeit = audioDaten.Merkmale.Zeit';

        % In CSV schreiben.
        writetable(merkmalTabelle, fullfile(pfad, datei));

        msgbox(sprintf('Merkmale erfolgreich exportiert nach:\\n%s', fullfile(pfad, datei)), 'Export erfolgreich');
    end

    %% Hilfsfunktionen
    %{
    @defgroup Utility_Functions Hilfsfunktionen
    @brief Enthält unterstützende Funktionen für die Audioverarbeitung und UI.
    %}

    %{
    @brief Entwirft eine Mel-Filterbank.
    @ingroup Utility_Functions
    @param fs Die Abtastrate des Signals.
    @param fftSize Die Größe der FFT.
    @param anzahlBands Die gewünschte Anzahl der Mel-Filterbänke.
    @param mindestFreq Die untere Frequenzgrenze für die Filterbank (Hz).
    @param maximalFreq Die obere Frequenzgrenze für die Filterbank (Hz).
    @return melFilter Die Mel-Filterbank-Matrix.
    @return cf Die Zentralfrequenzen der Mel-Filterbänke.
    %}
    function [melFilter, cf] = entwerfeMelFilterbank(fs, fftSize, anzahlBands, mindestFreq, maximalFreq)
        if nargin < 4
            mindestFreq = 0; %< Standard: 0 Hz.
        end
        if nargin < 5
            maximalFreq = fs/2; %< Standard: Nyquist-Frequenz.
        end

        % Frequenzgrenzen in Mel umrechnen.
        melMin = 2595 * log10(1 + mindestFreq/700);
        melMax = 2595 * log10(1 + maximalFreq/700);

        % Gleichmäßige Verteilung im Mel-Bereich.
        melPunkte = linspace(melMin, melMax, anzahlBands + 2);

        % Zurück in Frequenzbereich umrechnen (Hz).
        frequenzPunkte = 700*(10.^(melPunkte/2595) - 1);

        % Frequenzachsen für FFT-Bins.
        binFrequenzen = linspace(0, fs/2, fftSize/2 + 1);

        % Filterbank initialisieren.
        melFilter = zeros(anzahlBands, fftSize/2 + 1);

        % Dreieckige Filter erstellen.
        for b = 1:anzahlBands
            links = frequenzPunkte(b);
            mitte = frequenzPunkte(b+1);
            rechts = frequenzPunkte(b+2);

            % Aufsteigende Flanke des Dreiecksfilters.
            steigend = (binFrequenzen >= links & binFrequenzen <= mitte) ./ (mitte - links + eps);

            % Abfallende Flanke des Dreiecksfilters.
            fallend = (binFrequenzen > mitte & binFrequenzen <= rechts) ./ (rechts - mitte + eps);

            % Filter kombinieren, um die Dreiecksform zu bilden.
            melFilter(b,:) = steigend .* (binFrequenzen <= mitte) + fallend .* (binFrequenzen > mitte);
        end

        % Normalisierung (Fläche = 1).
        melFilter = melFilter ./ sum(melFilter, 2);
        cf = frequenzPunkte(2:end-1); %< Zentralfrequenzen der Filter.
    end

    %{
    @brief Liest Audiodaten, Abtastrate und Bittiefe aus einer WAV-Datei.
    Unterstützt nur PCM-WAV-Dateien mit 8, 16 oder 32 Bit.
    @ingroup Utility_Functions
    @param dateiname Der vollständige Pfad und Name der WAV-Datei.
    @return daten Die gelesenen Audiodaten (normalisiert auf [-1, 1]).
    @return fs Die Abtastrate in Hz.
    @return bits Die Bittiefe pro Sample.
    %}
    function [daten, fs, bits] = leseWavDatei(dateiname)
        fid = fopen(dateiname, 'r'); %< Öffnet die Datei im Lesemodus.
        if fid == -1
            error('Datei konnte nicht geöffnet werden: %s', dateiname);
        end

        try
            % RIFF Header lesen
            riff = char(fread(fid, 4, 'char*1')'); %< Liest "RIFF".
            if ~strcmp(riff, 'RIFF')
                error('Keine gültige RIFF-Datei');
            end

            % Gesamtgröße überspringen (4 Bytes).
            fseek(fid, 4, 'cof');

            % WAVE Format prüfen
            wave = char(fread(fid, 4, 'char*1')'); %< Liest "WAVE".
            if ~strcmp(wave, 'WAVE')
                error('Keine gültige WAV-Datei');
            end

            % fmt Subchunk finden
            gefundenFmt = false;
            while ~gefundenFmt && ~feof(fid)
                subchunkId = char(fread(fid, 4, 'char*1')'); %< Liest Subchunk ID.
                subchunkGroesse = fread(fid, 1, 'uint32');    %< Liest Subchunk Größe.

                if strcmp(subchunkId, 'fmt ')
                    gefundenFmt = true;
                else
                    fseek(fid, subchunkGroesse, 'cof'); %< Springt über unbekannten Subchunk.
                end
            end

            if ~gefundenFmt
                error('fmt Subchunk nicht gefunden');
            end

            % Audioformat lesen (1 = PCM)
            audioFormat = fread(fid, 1, 'uint16'); %< Liest Audioformat (z.B. PCM).
            if audioFormat ~= 1
                error('Nur PCM-WAV-Dateien werden unterstützt (Format: %d)', audioFormat);
            end

            % Kanäle
            anzahlKanaele = fread(fid, 1, 'uint16'); %< Liest Anzahl der Kanäle.
            % Abtastrate
            fs = fread(fid, 1, 'uint32'); %< Liest Abtastrate.
            % Byte-Rate überspringen (4 Bytes).
            fseek(fid, 4, 'cof');
            % Block-Align überspringen (2 Bytes).
            fseek(fid, 2, 'cof');
            % Bits pro Sample
            bits = fread(fid, 1, 'uint16'); %< Liest Bittiefe.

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
            bytesProSample = bits/8; %< Bytes pro Sample berechnen.
            gesamtSamples = subchunkGroesse / (anzahlKanaele * bytesProSample); %< Gesamtanzahl der Samples.

            switch bits
                case 8
                    daten = fread(fid, [anzahlKanaele, gesamtSamples], 'uint8')';
                    daten = (double(daten) - 128) / 128; %< Normalisierung für 8-bit unsigned.
                case 16
                    daten = fread(fid, [anzahlKanaele, gesamtSamples], 'int16')';
                    daten = double(daten) / 32768; %< Normalisierung für 16-bit signed.
                case 24
                    error('24-bit WAV wird nicht unterstützt'); %< @note MATLAB's fread unterstützt 24-bit nicht direkt.
                case 32
                    daten = fread(fid, [anzahlKanaele, gesamtSamples], 'int32')';
                    daten = double(daten) / 2147483648 ; %< Normalisierung für 32-bit signed.
                otherwise
                    error('Nicht unterstützte Bit-Tiefe: %d', bits);
            end

        catch ME
            fclose(fid); %< Datei bei Fehler schließen.
            rethrow(ME); %< Fehler erneut auslösen.
        end

        fclose(fid); %< Datei erfolgreich schließen.
    end

    %{
    @brief Schreibt Audiodaten in eine neue WAV-Datei.
    Unterstützt das Schreiben von 8, 16 und 32 Bit PCM-WAV-Dateien.
    @ingroup Utility_Functions
    @param dateiname Der vollständige Pfad und Name der zu schreibenden WAV-Datei.
    @param daten Die Audiodaten (erwartet im Bereich [-1, 1]).
    @param fs Die Abtastrate in Hz.
    @param bitsProSample Die Bittiefe pro Sample (8, 16 oder 32).
    %}
    function schreibeWavDatei(dateiname, daten, fs, bitsProSample)
        fid = fopen(dateiname, 'w'); %< Öffnet die Datei im Schreibmodus.

        % RIFF Header
        fwrite(fid, 'RIFF', 'char*1');
        dateiGroessePos = ftell(fid); %< Position zum Schreiben der Dateigröße.
        fwrite(fid, 0, 'uint32');     %< Platzhalter für Dateigröße.

        % WAVE Format
        fwrite(fid, 'WAVE', 'char*1');
        % fmt Subchunk
        fwrite(fid, 'fmt ', 'char*1');
        fwrite(fid, 16, 'uint32');     %< Subchunk Größe (16 für PCM).
        fwrite(fid, 1, 'uint16');      %< Audioformat (1 = PCM).
        fwrite(fid, size(daten,2), 'uint16'); %< Anzahl der Kanäle.
        fwrite(fid, fs, 'uint32');     %< Abtastrate.
        fwrite(fid, fs*size(daten,2)*bitsProSample/8, 'uint32'); %< ByteRate.
        fwrite(fid, size(daten,2)*bitsProSample/8, 'uint16'); %< BlockAlign.
        fwrite(fid, bitsProSample, 'uint16'); %< Bits pro Sample.

        % data Subchunk
        fwrite(fid, 'data', 'char*1');
        datenGroessePos = ftell(fid); %< Position zum Schreiben der Datengröße.
        fwrite(fid, 0, 'uint32');      %< Platzhalter für Datenbereich.

        % Audiodaten schreiben
        switch bitsProSample
            case 8
                datenZumSchreiben = uint8((daten * 128) + 128); %< Skaliert auf 0-255.
                fwrite(fid, datenZumSchreiben', 'uint8');
            case 16
                datenZumSchreiben = int16(daten * 32767); %< Skaliert auf -32768 bis 32767.
                fwrite(fid, datenZumSchreiben', 'int16');
            case 32
                datenZumSchreiben = int32(daten * 2147483647); %< Skaliert auf -2^31 bis 2^31-1.
                fwrite(fid, datenZumSchreiben', 'int32');
            otherwise
                fclose(fid);
                error('Nicht unterstützte Bit-Tiefe für das Schreiben: %d', bitsProSample);
        end

        % Dateigrößen aktualisieren
        dateiEndePos = ftell(fid); %< Aktuelle Position (Ende der Daten).
        % Datenbereich Größe aktualisieren.
        fseek(fid, datenGroessePos, 'bof');
        fwrite(fid, dateiEndePos-datenGroessePos-4, 'uint32');
        % Gesamtdateigröße aktualisieren.
        fseek(fid, dateiGroessePos, 'bof');
        fwrite(fid, dateiEndePos-8, 'uint32');

        fclose(fid); %< Datei schließen.
    end

    %{
    @brief Aktualisiert die Verarbeitungsparameter basierend auf Benutzereingaben
    und führt bei Bedarf eine Neuberechnung der Merkmale und Plots durch.
    @ingroup Utility_Functions
    @param quelle Das UI-Kontrollelement (Editierfeld), das den Callback ausgelöst hat.
    @param ~ Unbenutzter Event-Parameter.
    %}
    function aktualisiereParameter(quelle, ~)
        %< @brief Extrahiert den Parameternamen aus dem Tag des UI-Elements.
        parameterName = strrep(get(quelle, 'Tag'), 'Eingabe', '');
        neuerWert = str2double(get(quelle, 'String')); %< Konvertiert den String-Wert in eine Zahl.

        if isnan(neuerWert)
            errordlg('Ungültiger numerischer Wert!', 'Parameterfehler');
            set(quelle, 'String', num2str(audioDaten.Parameter.(parameterName))); %< Setzt den alten Wert zurück.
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

        % Parameter aktualisieren.
        audioDaten.Parameter.(parameterName) = neuerWert;

        % Bei Änderung von Audio-Parametern: Features neu berechnen.
        if ~isempty(audioDaten.ModifizierteDaten)
            if any(strcmp(parameterName, {'FensterLaenge', 'FensterUeberlappung', 'AnzahlFilterbaenke', 'MaximalFrequenz'}))
                extrahiereEdgeMLMerkmale(); %< Neuberechnung der Edge ML Merkmale.
                fuehre3DAnalyseDurch();     %< Neuberechnung der 3D Analyse.
            end
            aktualisiereAlleDarstellungen(); %< Aktualisiert alle Plots.
        end
    end

    %{
    @brief Skaliert die Y-Achsen-Limits der Zeitverlaufsplots automatisch
    basierend auf der maximalen Amplitude der Audiodaten.
    @ingroup Utility_Functions
    %}
    function automatischeSkalierung()
        maxAmplitude = max([max(abs(audioDaten.OriginalDaten(:))), max(abs(audioDaten.ModifizierteDaten(:)))]);
        audioDaten.YAchsenLimit = [-1.1*maxAmplitude, 1.1*maxAmplitude]; %< Fügt etwas Rand hinzu.
    end
end