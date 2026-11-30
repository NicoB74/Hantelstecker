# 🏋️ Hantelstecker

Berechnung und Darstellung der Scheibenaufteilung für das olympische Gewichtheben (IWF-Farbcode).

## Nutzung

`index.html` im Browser öffnen – kein Server, keine Installation nötig.

- **Zielgewicht** eingeben → die App berechnet die Hantelscheiben pro Seite
- **Hantelstange** wählbar: Herren (20 kg), Damen (15 kg), Jugend (10 kg), Technikstange (5 kg) oder eigenes Gewicht
- **Hantelklemmen** fest in Berechnung und Grafik berücksichtigt (Gewicht pro Stück einstellbar, Standard 2,5 kg; 0 = keine)
- **Scheibeninventar** pro Seite frei einstellbar (wird im Browser gespeichert), damit nur Scheiben vorgeschlagen werden, die auch vorhanden sind
- Visuelle Darstellung der beladenen Hantel in IWF-Farben (25 rot, 20 blau, 15 gelb, 10 grün, 5 weiß, 2,5 rot, 1,25 blau, 0,5 gelb)
- Bei nicht exakt erreichbaren Gewichten wird das nächstbeste erreichbare Gewicht vorgeschlagen

## Tests

Die Berechnungslogik liegt in `calc.js` und lässt sich mit Node prüfen:

```bash
node -e "const {calculatePlates, DEFAULT_INVENTORY} = require('./calc.js'); console.log(calculatePlates(100, 20, 0, DEFAULT_INVENTORY()));"
```

## macOS-App (SwiftUI)

Unter `mac/Hantelstecker/` liegt eine native SwiftUI-App mit derselben Funktionalität.

**Bauen (einmalig Xcode Command Line Tools installieren):**

```bash
xcode-select --install
cd mac
bash baue-app.sh
open Hantelstecker.app
```

Das Skript `baue-app.sh` baut eine klickbare App (`Hantelstecker.app`), die sich per Doppelklick starten lässt und z. B. in den Ordner „Programme“ gezogen werden kann.

Alternativ in Xcode: neues macOS-App-Projekt (Interface: SwiftUI) anlegen und beide Swift-Dateien ins Projekt ziehen – `HantelsteckerApp.swift` enthält den `@main`-Einstieg. Die Berechnungslogik in `Calc.swift` ist ein 1:1-Port der getesteten JavaScript-Logik in `calc.js`.
