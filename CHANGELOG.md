# Changelog

Aus Release-Tags und Conventional Commits erzeugt.

## v0.21.1+261230.1958.01856 — 2026-12-30

BashLib steht ab dieser Version unter Apache 2.0 statt EUPL 1.2 (T-100). Skripte mit set -e zeigen ohne CLITheme die Fehlermeldung, statt stumm abzubrechen (T-99).

### Fehlerkorrekturen

- Meldung „CLITheme fehlt“ kommt auch bei Skripten mit set -e (T-99) (`1f969c4`)

### Dokumentation

- BashLib steht ab 0.21.1 unter Apache 2.0 statt EUPL 1.2 (T-100) (`3b5c2cf`)

## v0.21.0+261128.1332.05ce66 — 2026-11-28

make install und make uninstall rufen pipx mit --quiet auf: Meldungen von pipx nur noch im Fehlerfall (T-98).

### Fehlerkorrekturen

- install und uninstall rufen pipx mit --quiet auf (T-98) (`f416a30`)

## v0.20.0+261128.1321.22e40 — 2026-11-28

Ausgabe nur noch über CLITheme: src/cli.lib.sh und src/make.lib.sh entfallen (T-96, T-97). Theme-Ausgabe aus cli.lib.sh von CLITheme über clitheme.lib.sh, Makefile-Hilfe aus make.lib.sh von CLITheme; make version und make tags entfallen, die Version steht im Kopf von make help. Setzt CLITheme ab 0.14.0 voraus.

### Inkompatible Änderungen

- Ausgabe im CLI-Theme nur noch aus cli.lib.sh von CLITheme (T-96) (`b0f405b`)
- make.lib.sh entfällt, Makefile-Ausgabe über die Libs von CLITheme (T-97) (`42bcd64`)

### Fehlerkorrekturen

- \_testMake.sh ohne geerbtes CLITHEME\_EXPORT aus make test (T-96) (`396df20`)
- setup baut die Stempel nach devtools install, clean ohne CLITheme (T-96, R1-F2, R1-F3) (`1eedfb1`)
- install nur im Hauptcheckout, README-Beispiel ohne eigenen Kopf (T-97, R1-F2, R1-F3) (`8f08293`)
- install prüft den Hauptcheckout vor jeder Einrichtung, auch mit make -j (T-97, R2-F1) (`0557d77`)

## v0.19.0+261127.1553.8152d — 2026-11-27

make setup baut eine tote .venv nach einem Python-Wechsel neu; Tests stellen fehlende Werkzeuge mit isoliertem PATH nach

### Fehlerkorrekturen

- tote .venv nach einem Python-Wechsel erkennen und neu bauen (T-93) (`eaad87f`)
- fehlende Werkzeuge mit minimalem PATH nachstellen (T-95) (`32d6d74`)
- fehlende Werkzeuge in einem isolierten PATH nachstellen (T-95, R1-F1, R1-F2) (`7c6acc1`)
- Ziel einer verlinkten .venv auf macOS und Linux prüfen (T-93, R1-F1, R1-F2) (`88e6a78`)

### Weitere Änderungen

- tote .venv mit rm -rf und venv neu bauen, ohne eigenen Link-Schutz (T-93, T-94) (`33040f5`)

## v0.18.0+261126.1918.612e2 — 2026-11-26

requires-python mit Obergrenze (\>=X.Y,\<X.Y) und findPythonFor in python.lib.sh

### Neue Funktionen

- Obergrenze in requires-python, findPythonFor (T-92) (`4a5cee1`)

### Fehlerkorrekturen

- findPythonFor unabhängig vom IFS, Beispiele korrekt (T-92, R1-F1, R1-F2) (`c4fa9c7`)

## v0.17.0+261126.1747.f2d4c — 2026-11-26

Befehle bashlib und bashlib-path ohne Python-Starter; readRequiresPython und findPython in python.lib.sh

### Neue Funktionen

- bashlib und bashlib-path als Bash-Skripte ohne Python-Starter (T-89) (`e21e9b2`)
- readRequiresPython und findPython in python.lib.sh (T-90) (`938232d`)

### Fehlerkorrekturen

- PYTHON aus der Umgebung erreicht make test-package (T-91) (`a1d2422`)
- bashlib-path ohne CDPATH, script-files ohne Kommentare (T-89, R1-F1, R1-F2) (`0a72b0e`)
- requires-python robuster lesen, macOS-Starter am Ziel erkennen (T-90, R1-F1–F4) (`2aee3d8`)
- macOS-Sperre ohne uname, METADATA-Kopf in beliebiger Reihenfolge (T-90, R2-F1, R2-F2) (`190f455`)

## v0.16.0+261125.1306.5dfd6 — 2026-11-25

Prüf-Targets richten selbst ein (requireMakeSetup, require-tools), make uninstall mit uninstallPackage, Einrichtungsstempel über devtools tstamp, Bump-Guards nennen Ursache

### Fehlerkorrekturen

- Bump-Funktionen melden, was ihre Prüfung gefunden hat (T-86) (`fd1d4d1`)
- Bare-Repo gilt als kein Arbeitsbaum (T-86, R1-F1) (`de96b01`)
- Makefile und make.lib.sh an die makefile-conventions angleichen (T-87) (`7aa9504`)
- hints nennt für andere Projekte .dev-tools.conf.sh und make setup (T-87) (`73f9512`)
- DEVTOOLS\_TAG auf v0.10.0, hints ohne Starter-Installation (T-87, R1-F1, R1-F2) (`0bd57ab`)

## v0.15.0+261124.1611.6224d — 2026-11-24

make setup bringt Werkzeuge nach .tools/, make build und build-check, docs-check prüft bashlib --skill, Kennzeichnung — Maintainer entfällt

### Inkompatible Änderungen

- showMakeTargets wertet „— Maintainer“ nicht mehr aus (T-85) (`223d5ca`)

### Neue Funktionen

- setup bringt Werkzeuge nach .tools/, build und build-check (T-77) (`c6b349f`)
- Ausgabe von bashlib --skill über SKILLS prüfen (T-82) (`d0f1576`)

### Fehlerkorrekturen

- hints ohne devtools command, Werkzeuge über make setup (T-79) (`69b3c77`)
- Theme-Dateien legt make install an, nicht make setup (T-77, R1-F2) (`b253d90`)

### Weitere Änderungen

- Kennzeichnung „— Maintainer“ entfernt (T-84) (`f6df7b0`)

### Dokumentation

- semVerBump nimmt Vorgemerktes in den Bump-Commit (T-83) (`43e5fa0`)
- Quelle von DevTools nur in .dev-tools.conf.sh (T-77) (`101b705`)

## v0.14.0+261119.1230.2ace6 — 2026-11-19

bashlib --skill beschreibt Befehle und Bibliotheken für Agenten als Markdown, --help nennt die Option

### Neue Funktionen

- --skill beschreibt Befehle und Bibliotheken fuer Agenten (T-81) (`8dadb14`)

### Fehlerkorrekturen

- --skill nennt Mitgeladenes nur im Agenten-Block (T-81, R1-F1) (`65ca9e2`)

## v0.13.0+261110.1712.e9cc5 — 2026-11-10

installCliThemes für make setup, make changelog schreibt CHANGELOG.md, MSG und Checkout-Pfad werden beim Einlesen nicht mehr ausgewertet

### Fehlerkorrekturen

- Checkout-Pfad in eval erst nach dem Lesen einsetzen (T-75, R1-F1) (`5a89323`)
- override MSG vor das erste $(shell …) ziehen (T-76) (`67c302a`)

### Weitere Änderungen

- Makefile aufräumen – installCliThemes, changelog schreibt die Datei (T-75) (`671d399`)

## v0.12.0+261110.1615.6038e — 2026-11-10

Theme einmal je make-Lauf und ohne eval, Hilfekopf deutsch bei deutscher Sprache (auch macOS-Systemsprache), make.lib.sh ohne tools.lib.sh

### Inkompatible Änderungen

- make.lib.sh bindet nur cli.lib.sh und version.lib.sh ein (T-74) (`690eddc`)

### Neue Funktionen

- showMakeHeader gibt den Hilfekopf bei deutscher Sprache deutsch aus (T-69) (`34fa1ef`)
- ohne Sprachvariablen gilt unter macOS die Systemsprache (T-72) (`d0ea152`)

### Fehlerkorrekturen

- themeImport setzt nur bekannte Namen, andere bleiben ungesetzt (T-70) (`edb8c7a`)

### Geschwindigkeit

- clitheme einmal je make-Lauf, Export ohne eval übernehmen (T-70) (`b765bd4`)

### Weitere Änderungen

- Namen nur über die Liste in themeImport zulassen (T-70) (`caf4a28`)

## v0.11.0+261109.1631.11aca — 2026-11-09

make tag-\* ruft tag-version direkt auf, tools.lib.sh ohne make.lib.sh, Sicherheits- und Qualitätsprofil

### Inkompatible Änderungen

- tools.lib.sh bindet make.lib.sh nicht mehr ein (T-55) (`dd4334e`)

### Neue Funktionen

- tag-\* nutzt tag-version aus ProjectTools (T-65) (`51ffec7`)

### Fehlerkorrekturen

- tag-\*-Hilfezeilen unter 100 Zeichen halten (T-63) (`1b04e8d`)
- Review-Befunde R1 zu tag-version (T-65) (`276d446`)
- Review-Befunde R2 zu tag-version (T-65) (`48d86f6`)

### Dokumentation

- tools.lib.sh ohne make.lib.sh als Breaking Change kennzeichnen (T-55) (`077e821`)
- CHANGELOG-Abschnitt auf Deutsch benennen (T-55 R1-F1) (`687f688`)

## v0.10.0+261107.2008.262c2 — 2026-11-07

cli.lib.sh bricht unter Bash \< 5 mit Meldung und Installationshinweis (brew install bash) ab, auch beim Einbinden über tools.lib.sh

### Neue Funktionen

- cli.lib.sh bricht unter Bash \< 5 mit Meldung und Installationshinweis ab (T-62) (`6a98023`)

## v0.9.0+261107.1447.9f229 — 2026-11-07

make install über installEditablePackage (pipx-Rezept in make.lib.sh); showMakeTargets zeigt Server-Targets mit ##R und ##D wieder an

### Neue Funktionen

- installEditablePackage – pipx-Rezept von make install als Funktion in make.lib.sh (T-60) (`cc541b1`)
- showMakeTargets zeigt Server-Targets mit ##R und ##D (T-59) (`85d622f`)

### Dokumentation

- deutscher Hilfetext im install-Beispiel von installEditablePackage (T-60) (`204f91c`)

## v0.8.0+261107.1105.c9a53 — 2026-11-07

Makefile-Ausgabe zeilenweise: printMakeHeading, printMakeValue, showMakeTargets; showMakeHelp, showMakeInfo und showMakeHints entfernt

### Inkompatible Änderungen

- Makefile-Ausgabe zeilenweise – printMakeHeading, printMakeValue, showMakeTargets (T-58) (`d1d8ba7`)

## v0.7.0+261106.2017.0e5e1 — 2026-11-06

Kopfzeilen der Makefile-Hilfe im Theme (showMakeHeader, showMakeHelp --project), Makefile ohne clitheme export --make

### Neue Funktionen

- Kopfzeilen der Makefile-Hilfe im Theme (T-57) (`f3d6b20`)

## v0.6.0+261106.1941.8649f — 2026-11-06

Theme aus clitheme, neue cli.lib.sh, make.lib.sh und python.lib.sh, einheitliches Hilfeformat

### Inkompatible Änderungen

- Farben und Abstände aus clitheme export statt eigenem Theme-Leser (T-42) (`bf748a8`)
- requireCommand, readPackageName/readPackageCommands; styles.lib.sh und Bash-3.2-Reste entfernt (T-54) (`10272f2`)

### Neue Funktionen

- Makefile-Hilfe und Hinweise im CLI-Theme mit make.lib.sh (T-45) (`8db35ae`)
- printThemeOption und printThemeExample für die Hilfe von Skripten (T-22) (`c4b72d7`)
- showMakeInfo für make info – Name/Wert-Zeilen im Theme (T-46) (`abc4721`)
- requireMakeSetup prüft die Einrichtung für Prüf-Targets (T-47) (`71377b8`)
- ensurePythonVenv legt eine venv mit Mindestversion an (T-48) (`2cddb4b`)

### Fehlerkorrekturen

- make.lib.sh auch unter Bash 3.2, Tests mit echtem clitheme (T-45 R1) (`6edf902`)
- scheiterndes clitheme export eigens melden, Tests mit echtem clitheme (T-42 R1) (`470b7ee`)
- make info ohne eigenen Ersatztext, README-Satz für drei Funktionen (T-46 R1) (`3778b5a`)
- requireMakeSetup bricht bei --hooks/--make ohne Wert mit Exit 2 ab (T-47 R1) (`5a42d78`)
- ensurePythonVenv nimmt für --min nur X.Y (T-48 R1) (`b42e3d5`)

### Weitere Änderungen

- Ausgabe im CLI-Theme in eigene cli.lib.sh, tools.lib.sh nur Allzweck-Helfer (T-53) (`8e8318f`)
- Statuszeilen über printThemeStatus, version/tags über make.lib.sh (T-56) (`c007b6e`)

### Dokumentation

- Bash 5 als Voraussetzung nennen (`20e8d75`)
- README auf Englisch, deutsche Fassung als README.de.md (T-4) (`f144c68`)
- themeEscape in der Tabelle der Helfer (T-56) (`316a6b4`)

## v0.5.0+261105.2226.e848e — 2026-11-05

semVerNext, gitListReleaseTags, showProjectVersion und showReleaseTags, make help mit Versionsvorschau, Release nur auf master, Werkzeugprüfung über devtools

### Neue Funktionen

- semVerNext, gitListReleaseTags und Anzeige für make version/tags (`c6a0177`)

### Fehlerkorrekturen

- tag-\* nur auf master, develop danach vorgespult (`a3860f8`)
- ohne pipx klare Meldung statt roher Fehler oder leerer Zeilen (`74546dd`)

### Weitere Änderungen

- Werkzeugprüfung über devtools statt eigener Versionslogik (`eae663f`)

### Dokumentation

- vorhandenes egg-info bleibt bestehen, pip aktualisiert es (`3767b6f`)
- Ablauf-Erklärung aus der Entwicklerdoku, Begründung bleibt im Makefile (`008baa9`)

## v0.4.0+261105.1713.51c76 — 2026-11-05

CLI-Theme in colors.lib.sh (cli-theme), Theme-Helfer, assert.lib.sh, Befehl bashlib, make install, gitReleaseTag

### Neue Funktionen

- Theme-Helfer lesen die CLI-Theme-Datei (`401b453`)
- make setup legt die CLI-Themes mit cli-theme install an (`08db8b5`)
- Befehl bashlib zeigt Version und Befehle des Pakets (`b1d7973`)
- gitReleaseTag liefert den Release-Tag eines Commits (`9902d74`)
- Helfer für alle Theme-Rollen, Beispiel nutzt sie (`72d6642`)
- bashlib-Übersicht wie projecttools, make install (`fd70b0d`)

### Fehlerkorrekturen

- Bump-Funktionen committen leise und brechen bei Commit-Fehler ab (`3887804`)
- pre-commit und post-commit ohne Probleme still (`5ff28cd`)
- tag-\* melden je Schritt eine Statuszeile (`8503b89`)
- geerbte THEME\_\*-Exporte überstimmen die Theme-Datei nicht (`83fe293`)
- bashlib nennt bei überzähligem Argument den Zusatz (`117f766`)
- getPackageName und make hints/version nehmen nur Release-Tags (`d5fe2be`)
- info zeigt Farbzustand und geladenes Theme richtig an (`569047b`)
- ShellCheck-Meldungen in tools.lib.sh behoben (`5465ce5`)
- scriptToDoc und repeat beenden Skripte unter set -e nicht (`4b9cf17`)
- themeAccent/themeMark setzen vor der Rückkehrfarbe zurück (`2390bbf`)
- Changelog-Sprache unabhängig von der Locale der Shell (`96e3a99`)

### Weitere Änderungen

- tag-\* committen den Changelog mit changelog --commit (`9e51cf9`)
- Asserts als Bibliothek src/assert.lib.sh (`a501e40`)
- checkStatus nach assert.lib.sh, test.lib.sh entfernt (`f70916a`)

### Dokumentation

- Beispiel-CLI mit CLI-Theme (help, info, hints, Fehler) (`257edea`)
- themeAccent/themeMark nur an Theme-Helfer oder themeStyle (`5c5bc00`)
- CLI-Theme ab BashLib 0.4.0 (`4c8ba8e`)

## v0.3.0+261103.1253.f86e0 — 2026-11-03

Tag-Funktionen pushen nicht mehr

### Inkompatible Änderungen

- Tag-Funktionen taggen nur lokal, Push als eigener Schritt (`6934fb3`)

### Fehlerkorrekturen

- tag-\* committen CHANGELOG.md lokal, kein push-Target (`85a58d2`)
- Hinweis nach dem Taggen ohne Push-Befehl (`599569a`)

## v0.2.0+261031.2038.b22f0 — 2026-10-31

Makefile nach Konventionen, gescheiterter Push wird gemeldet, Paketname in hints

### Neue Funktionen

- Makefile nach makefile-conventions mit Setup, Prüflauf und Versionierung (`8543b3a`)
- hints und info nennen den Python-Paketnamen (`55ff7da`)

### Fehlerkorrekturen

- gescheiterten git push melden statt mit Exit 0 weiterzulaufen (`cc8ce2f`)
- Testskripte laufen auch in Pfaden mit Leerzeichen (`4081ab8`)
- Maintainer-Targets in make help kennzeichnen (`eacc2ac`)

### Dokumentation

- Beschreibung der tag-\*-Targets in make help kürzen (`3cc46bc`)

## v0.1.0 — 2026-10-28

BashLib als pip-Paket (mmit-bashlib) mit Befehl bashlib-path

### Neue Funktionen

- BashLib als pip-Paket mit Befehl bashlib-path installierbar machen (`4bd9591`)

### Fehlerkorrekturen

- Makefile läuft ohne MakeLib mit Ersatzfarben (`deac74d`)
- ohne MakeLib keine Ersatzfarben, Ausgabe ohne Farben (`49545e3`)
- Version mit readProjectVersion statt sed lesen (`d657ebd`)

### Dokumentation

- README auf Einbinden, Voraussetzungen und BASH\_LIBS ausrichten (`611298f`)
- DEV\_MAKE zeigt auf MakeLib/src (`27896d3`)
