/**
 * @mainpage WAVE-Audiodatenverarbeitung - Dokumentation
 *
 * @section intro_sec Einführung
 *
 * Herzlich willkommen zur Dokumentation der MATLAB-Anwendung zur WAV-Audiodatenverarbeitung.
 * Dieses Projekt bietet eine umfassende grafische Benutzeroberfläche (GUI) für die Analyse,
 * Bearbeitung und Visualisierung von WAV-Audiodateien. Es ist darauf ausgelegt, sowohl
 * klassische Audiosignalverarbeitungsaufgaben als auch spezialisierte Merkmalsextraktion
 * für Anwendungen im Bereich Edge Machine Learning (z.B. Edge Impulse) zu unterstützen.
 *
 * @subsection features_sec Hauptfunktionen
 *
 * Die Anwendung umfasst die folgenden Kernfunktionen:
 * - **Dateiverwaltung:** Laden und Speichern von WAV-Audiodateien.
 * - **Audiowiedergabe:** Abspielen der Original- und modifizierten Audiodaten.
 * - **Signalbearbeitung:** Exponentielle Glättung von Audiosignalen.
 * - **Klassische Audioanalysen:**
 * - Zeitverlaufsdarstellung
 * - Spektrogramm
 * - Mel-Spektrogramm
 * - Mel-Frequenz-Kepstrum-Koeffizienten (MFCC)
 * - 3D-Frequenzanalyse
 * - **Edge ML Merkmalsextraktion:** Berechnung von MFCC-, spektralen, Delta- und Delta-Delta-Merkmalen
 * für die Verwendung in TinyML/Edge AI Projekten.
 * - **Interaktive Visualisierung:** Alle Analysen werden in übersichtlichen Plots innerhalb der GUI dargestellt.
 * - **Parameteranpassung:** Flexible Einstellung relevanter Parameter über die Benutzeroberfläche.
 * - **Merkmalsexport:** Export der extrahierten Merkmale als CSV-Datei für die Weiterverarbeitung.
 *
 * @subsection architecture_sec Architektur und Design
 *
 * Das Projekt ist in einer einzelnen MATLAB-Funktion strukturiert, die eine GUI implementiert.
 * Die Kernlogik ist in verschachtelten Funktionen organisiert, um Datenkapselung zu gewährleisten
 * und den globalen Variablenraum zu minimieren. 
*/