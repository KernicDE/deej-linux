# di-tui auf deej Slider 4 legen

## Ziel
`di-tui` soll über den bestehenden deej-Hardware-Slider 4 lautstärkeregelt werden.

## Hintergrund
`di-tui` ist ein Terminal-UI-Player für di.fm Premium. Er erscheint als PulseAudio/PipeWire-Client unter dem Prozessnamen `di-tui`. Das `deej-linux`-Projekt mappt Hardware-Slider über Prozessnamen auf Lautstärke-Sessions.

## Ansatz
`di-tui` wird der Liste von Slider 4 in `config.yaml` hinzugefügt (keine eigene Slider-Nummer, kein Umbau).

## Änderungen
1. `~/deej/config.yaml` (aktive Config): `di-tui` zu Slider 4 hinzufügen.
2. `~/Development/deej-linux/config.yaml` (Repo-Quelle): Gleiche Änderung, damit Repo und aktive Config synchron bleiben.
3. `systemctl --user restart deej.service` ausführen, damit die neue Config geladen wird.

## Erfolgskriterium
Nach dem Neustart ändert der physische Slider 4 die Lautstärke der `di-tui`-Audio-Session in PipeWire/PulseAudio.

## Rollback
- Backup der beiden `config.yaml`-Dateien vor der Änderung.
- Bei Problemen Dateien wiederherstellen und `deej.service` neu starten.
