# Dur-Moll-Trainer

Übungsapp für Dur- und Moll-Dreiklänge. Läuft direkt im Browser, auch am Handy.

**App öffnen:** https://loaxleo.github.io/Dur-Moll-Trainer/

- **Klavier:** Dreiklänge auf der Klaviatur abzählen, in Noten sehen und anhören
- **Vergleich:** Dur und Moll nebeneinander sehen und den 1. und 2. Ton direkt vergleichen
- **Gehör:** Dreiklang zweimal hören, Dur oder Moll wählen. Als Hilfe nur den 1. und 2. Ton oder den 1. bis 3. Ton abspielen
- **Noten:** Dreiklänge im Violinschlüssel benennen und notieren
- **Prüfung:** Gehörprüfung mit 10 Dreiklängen oder gemischte Aufgabe mit 4 Punkten

## Installieren

**Windows:** [Dur-Moll-Trainer.zip herunterladen](https://github.com/loaxleo/Dur-Moll-Trainer/releases/latest/download/Dur-Moll-Trainer.zip), entpacken, `Install.cmd` doppelklicken. Das Setup baut auf deinem PC ein kleines Programm aus `windows/App.cs`, legt Verknüpfungen auf dem Desktop und im Startmenü an, öffnet die App und löscht danach die ZIP-Datei und den entpackten Ordner. Andere Dateien bleiben unberührt. Zeigt Windows «Der Computer wurde durch Windows geschützt»: *Weitere Informationen → Trotzdem ausführen*.

**Handy:** App-Seite öffnen, im Browsermenü *Zum Startbildschirm hinzufügen*.

**Updates** kommen beim Öffnen automatisch. Ein Klick auf die Versionsnummer oben rechts sucht sofort danach. Nach dem ersten Start läuft die App auch offline.

**Deinstallieren:** Windows-Einstellungen → Apps → Dur-Moll-Trainer.

## Technisch

Neue Version veröffentlichen: in `index.html` die Nummer bei `<meta name="version">` erhöhen und pushen. Ändert sich etwas unter `windows/`, zusätzlich `<meta name="shell">` und `Shell` in `windows/App.cs` erhöhen: Die App bietet dann die Installation an. Tag und Release entstehen automatisch.

Die App steckt in `index.html`. Statistik und Ergebnisse bleiben im eigenen Browser gespeichert.

Die Notensymbole stammen aus der Schrift Bravura (SIL Open Font License, siehe `Bravura-LICENSE.txt`).
