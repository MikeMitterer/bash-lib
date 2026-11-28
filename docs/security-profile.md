# Sicherheitsprofil

Was in diesem Projekt schutzwürdig ist und welche Grundsatzentscheidungen
gelten. Ein Konzeptticket, das den Aufbau der App berührt, prüft und ergänzt
es. Bei jedem Code-Ticket prüfen Implementer und Reviewer den Diff dagegen
(Guard `security`, Bericht ist Pflicht).
Leere Abschnitte heißen „noch nicht entschieden“; „keine“ ist eine Entscheidung.

**BashLib ist eine Bibliothek ohne eigenen Dienst und läuft mit den Rechten des
aufrufenden Skripts.** Die Risiken liegen dort, wo Code ausgeführt wird, den
BashLib nicht selbst enthält: Werkzeuge aus dem Netz, `eval` und gesourcte
Einstellungsdateien. Dazu kommen Registry-Zugangsdaten und `rsync --delete` im
Altbestand von `docker.lib.sh`, `samples.lib.sh` und `webapp.lib.sh`.

## Übersicht

- [Sensible Daten](#sensible-daten)
- [Speicherorte](#speicherorte)
- [Geheimnisse](#geheimnisse)
- [Anmeldung](#anmeldung)
- [Zugriffe von außen](#zugriffe-von-außen)
- [Ausführung](#ausführung)

## Sensible Daten

BashLib führt keine eigenen Daten und keine personenbezogenen Daten. Schutzwürdig
sind nur Zugangsdaten, die beim Aufruf durchlaufen oder neben dem Projekt liegen:

- Docker-Hub-Passwort oder Access-Token (`loginToDockerHub` in `docker.lib.sh`)
- ECR-Anmeldedaten von `aws ecr get-login-password` (`docker.lib.sh`)
- Jenkins-Zugangsdaten im nicht versionierten lokalen Hook, den
  `.githooks/post-commit` weiter aufruft
- `JENKINS_JOB_TOKEN` in `.jenkins`, siehe [Speicherorte](#speicherorte)

[↑ Übersicht](#übersicht)

## Speicherorte

| Was | Wo | Rechte und Prüfung |
|---|---|---|
| Docker-Hub-Zugang | Datei aus `DOCKER_PW_FILE`; den Pfad setzt das aufrufende Skript | Der Hinweis in `loginToDockerHub` nennt `chmod 600`; die Funktion prüft nur, ob die Datei existiert, nicht ihre Rechte |
| Registry-Anmeldungen | `~/.docker/config.json`, verwaltet von `docker login` | `checkCHCRLogin` sucht darin nur nach `ghcr.io` und gibt nichts daraus aus |
| Zeitpunkt des letzten Logins | `.last_login` im aktuellen Ordner (`loginToDockerHub`) | enthält nur das Datum |
| Jenkins-Zugang für den Trigger | nicht versionierter Hook unter `.git/hooks/post-commit` | außerhalb des Repositorys |

Zugangsdaten gehören nicht ins Repository, das öffentlich ist. Das ist eine
Konvention; keine Prüfung setzt sie durch.

**Bewusste Abweichung:** `.jenkins` enthält `JENKINS_JOB_TOKEN`. Im Repository
liest ihn sonst niemand. Der Eintrag bleibt, weil das Token nach Entscheidung
des Menschen nichts schützt (q-40, Option C).

[↑ Übersicht](#übersicht)

## Geheimnisse

Geheimnisse erreichen `docker login` über die Standardeingabe, nicht über die
Kommandozeile. So tauchen sie nicht in der Prozessliste auf. Das ist eine
Konvention, denn kein Test führt diese Aufrufe aus.

- **Docker Hub:** `loginToDockerHub` leitet die Datei aus `DOCKER_PW_FILE` nach
  `docker login --password-stdin`.
- **ECR:** `aws ecr get-login-password` wird nach `docker login --password-stdin`
  geleitet, an allen Login-Stellen von `docker.lib.sh`.
- **GHCR:** BashLib meldet sich nicht selbst an. `checkCHCRLogin` nennt den
  einmaligen Befehl mit dem Platzhalter `<PAT>` und bricht ab, wenn kein Login
  vorliegt.

[↑ Übersicht](#übersicht)

## Anmeldung

Keine. BashLib hat keine Benutzer, Sitzungen oder Tokens, denn es ist eine
Bibliothek ohne Dienst. Anmeldungen an Registries und per SSH bleiben bei
`docker`, `aws` und `ssh`.

[↑ Übersicht](#übersicht)

## Zugriffe von außen

BashLib vertraut dem aufrufenden Skript und seiner Umgebung. Werte, die nur
angezeigt oder weitergereicht werden, dürfen keinen Shell-Text ausführen; Dateien
und Pfade, die BashLib ausführt, werden nicht geprüft.

**Eingaben, die nie als Code laufen dürfen** (jede mit Test):

| Eingabe | Stelle | Durchgesetzt von |
|---|---|---|
| `MSG` bei `make tag-*` | `Makefile`: `override MSG` vor dem ersten `$(shell …)` (sonst wertet Make den Wert beim Einlesen aus), im Rezept als Umgebungsvariable | `test/_testMakeTag.sh` |
| Checkout-Pfad, auch mit `'` und `$(…)` | `Makefile`: `WORKSPACE_SQ`, `BASH_ENV` über `BASH_LIBS` | `test/_testMake.sh` |
| Release-Tag aus `repo-info` | `Makefile`, Target `hints` | `test/_testMakeHints.sh` |
| Werte aus `clitheme export --bash` und `CLITHEME_EXPORT` | `themeImport` in `cli.lib.sh` von CLITheme, ohne `eval`; Prüfung und Test liegen in CLITheme | CLITheme (`tests/test_cli_lib.py`) |
| Hinweistext für `requireCommand` | `requireCommand` in `apps.lib.sh`, über die Helfer aus `cli.lib.sh` von CLITheme: Werte erscheinen wörtlich | `test/_testHelpers.sh` |
| `CLI_LIBS` aus der Umgebung | `clitheme.lib.sh` bindet `${CLI_LIBS}/cli.lib.sh` ein, sonst den Ordner von `clilib-path` aus dem `PATH`: Wer diese Werte setzt, bestimmt den Code, der dabei läuft (wie bei `BASH_LIBS`) | `test/_testLibLayout.sh` (Fall ohne CLITheme) |
| Befehlsnamen aus `pyproject.toml` | `readPackageCommands` in `version.lib.sh`, ungültige Namen fallen weg | `test/_testHelpers.sh` |

Der Befehl `bashlib` (`bin/bashlib`) gibt Werte aus den Paket-Metadaten, aus
`pyproject.toml` und aus den Skriptköpfen nur als Argumente an `printf` und die
Theme-Helfer weiter, nie als Code. Das ist beim Lesen geprüft, aber nicht durch
einen Test abgesichert.

**Eingaben, denen BashLib voll vertraut** (keine Prüfung):

| Eingabe | Stelle | Folge |
|---|---|---|
| `BASH_LIBS` | jede Einbindezeile in `src/` | Die Dateien dort werden gesourct. Das `Makefile` setzt es fest auf `src` des eigenen Checkouts, `bashlib` auf die Ausgabe von `bashlib-path` daneben |
| `direct_url.json` im `dist-info` einer editierbaren Installation | `bin/bashlib-path`, `bin/bashlib` | pip schreibt den Ort des Klons beim Installieren; `bashlib-path` gibt dessen `src/` aus, `bashlib` startet `bin/bashlib` des Klons (`test/_testBashlibCommand.sh`) |
| `.rsync` im Beispielordner | `samples.lib.sh` | wird gesourct |
| `RSYNC_SETTINGS` | `webapp.lib.sh` | wird gesourct |
| Maschinenname für `docker-machine` | `docker.lib.sh` | steht ohne Anführungszeichen im Befehl, dessen Ausgabe `eval` ausführt |

[↑ Übersicht](#übersicht)

## Ausführung

### Installation und Werkzeuge

| Vorgang | Stelle | Was läuft, wer legt es fest |
|---|---|---|
| Werkzeuge einrichten und prüfen | `DEV_TOOLS` im `Makefile`, genutzt von `setup`, `require-tools`, `info` und `build`; `devtools tstamp` beim Einlesen des Makefiles, also bei jedem `make`-Aufruf | Der einmal je Rechner installierte Starter `devtools` läuft ohne die Git-Variablen eines Hooks; verlangt `DEVTOOLS_TAG` in `.dev-tools.conf.sh` einen anderen Stand, lädt er diesen und gibt an ihn weiter. Ein Tag ist kein fester Commit |
| `make docs-check` | `SKILLS` in `.docs-check.conf.sh` | `docs-check` startet `bin/bashlib --skill` des Checkouts und `--help` der Befehle und lädt jede genannte `*.lib.sh` in einer eigenen Bash, mit denselben Rechten wie die Config |
| ProjectTools, CLITheme | `.dev-tools.conf.sh` | `make setup` installiert sie mit `devtools --project install` am dortigen Tag nach `.tools/` des Checkouts, mit rechnerlokaler Zuordnung aus den lokalen Repos, sonst von GitHub; `.tools/bin` steht im Makefile vorn im `PATH`; `CLI_LIBS` kommt im Makefile aus `.tools/bin/clilib-path`. `CLITHEME_INSTALL` in `clitheme.lib.sh` nennt nur den Befehl |
| `make build`, `make build-check` | `Makefile`, `scripts/build-check.sh` | `build` holt die Build-Abhängigkeiten aus dem Paketindex; `build-check` installiert das Wheel mit pipx in ein temporäres `PIPX_HOME`, GitHub ist dabei auf eine ungültige Adresse umgelenkt |
| `make install`, `make uninstall` | Targets im `Makefile` | `pipx install --force --quiet --editable` mit dem eigenen Checkout, `pipx uninstall --quiet` mit dem Paketnamen aus `pyproject.toml` (nur erlaubte Zeichen); Fehler von pipx bleiben sichtbar (`test/_testMakeInstall.sh`). Danach legt `clitheme install` fehlende Theme-Dateien im Config-Ordner des Users an (`test/_testSetup.sh`) |
| venv anlegen | `ensurePythonVenv` in `python.lib.sh` | `pip install` mit den Argumenten des Aufrufers; Fehler werden gemeldet (`test/_testPython.sh`) |
| Interpreter suchen | `findPython` in `python.lib.sh`, auch über `findPythonFor` und `ensurePythonVenv` ohne `--python` | startet jedes `python3` und `python3.N` im `PATH` mit einer festen Versionsabfrage (`-c`, keine Werte von außen); welche das sind, legt der `PATH` des Aufrufers fest. `/usr/bin/python3` von macOS nur mit Command Line Tools (`test/_testPython.sh`) |
| `make test-package` | `test/package.test.sh` | `pip` holt setuptools aus dem Paketindex, in temporäre venvs; nicht Teil von `make check` |
| `make setup` | `Makefile` | setzt `core.hooksPath` auf `.githooks`. Danach laufen die Hooks des Checkouts bei jedem Commit, `post-commit` startet zusätzlich den lokalen Hook. Legt die `.venv` an (`pip install build`); startet `.venv/bin/python` nicht oder ist `.venv` ein Link, löscht es sie mit `rm -rf` und legt sie mit `venv` neu an. `rm -rf` entfernt bei einem Link nur den Link; pip installiert nie in sein Ziel, nur `devtools tstamp` beim Einlesen kann dort `.dependencies` schreiben (`test/_testSetup.sh`) |

### Fremde Befehle

| Befehl | Stelle | Über eine Shell | Exit-Code |
|---|---|---|---|
| `clitheme export --bash` | `themeLoad` in `cli.lib.sh` von CLITheme; einmal je make-Lauf im `Makefile` (`CLITHEME_EXPORT` aus `.tools/bin/clitheme`) | kein `eval`: `themeImport` liest die Zuweisungen selbst; geprüft in CLITheme | geprüft; bei Fehler oder unpassender Ausgabe ohne Farben und ein Hinweis |
| `docker-machine env` | `docker.lib.sh` | Ausgabe läuft durch `eval`, ohne Anführungszeichen | nicht geprüft |
| `tag-version`, `changelog`, `docs-check`, `repo-status`, `repo-info` | Rezepte im `Makefile` | Rezeptzeile von Make | Make bricht beim ersten Fehler ab; `require-tools` prüft ProjectTools vorher und ruft bei Bedarf einmal `make setup` auf |
| `docker`, `aws` | `docker.lib.sh` | direkt, ECR-Login als Pipe | nicht geprüft, außer das aufrufende Skript setzt `set -e` |
| `rsync --delete`, `ssh` | `samples.lib.sh`, `webapp.lib.sh` | direkt, Ziel ohne Anführungszeichen; **löscht auf dem Zielrechner** | nicht geprüft, außer das aufrufende Skript setzt `set -e` |

Die Bibliotheken in `src/` setzen selbst kein `set -e`. In `src/`, `Makefile` und
`.githooks` steht `git push` nur in Kommentaren: `make tag-*` bleibt lokal, belegt
von `test/_testMakeTag.sh`. Login, Push und `rsync` führt kein Test aus.

### Löschende Befehle

Vollständig für `src/`, `Makefile`, `python/` und `.githooks`. Keine dieser
Stellen fragt nach. Geprüft wird höchstens, ob ein Wert oder Ordner vorhanden ist,
etwa `RSYNC_DESTINATION` und `DEPLOY_DIR` vor dem `rsync` in `samples.lib.sh`, nie
sein Inhalt. Das ist am Code gelesen; keine Prüfung hält es fest.

| Befehl | Stelle | Was verloren geht, woher der Wert kommt |
|---|---|---|
| `rsync --delete` | `samples.lib.sh`, `webapp.lib.sh` | Dateien am Ziel, die im Quellordner fehlen. Das Ziel `RSYNC_DESTINATION` kommt aus den gesourcten Einstellungen; `webapp.lib.sh` kennt zusätzlich einen Probelauf (`dry-run`) |
| `docker compose down --volumes` | `stopContainer` in `docker.lib.sh` | **Volumes, schon ohne Argumente:** Der zweite Parameter steht auf `clear`, erst `keep` oder `false` schont sie. Die Compose-Datei nennt der Aufrufer |
| `rm -rf "${DEPLOY_DIR}"` | `deploySamples` in `samples.lib.sh` | Der Ordner liegt im Beispielordner aus den Argumenten. `DEPLOY_DIR` setzt die Bibliothek, aber nicht `readonly`, also kann der Aufrufer es überschreiben. Das `cd` davor wird nicht geprüft; scheitert es, löscht der Befehl im aktuellen Ordner |
| `rm -rf .dart_tool`, `rm -f web/index.html.bak` | `deploySamples` in `samples.lib.sh` | feste Namen, im selben Ordner wie oben |
| `build_runner --delete-conflicting-outputs` | `samples.lib.sh` | erzeugte Dateien, die Dart-Werkzeuge entscheiden |
| `mv` auf den Zielordner | `syncToLocalDir` in `fs.lib.sh` | nichts: Der Ordner aus dem Argument wandert in den Backup-Ordner |
| `rm -rf .venv`, `rm -rf -- .venv .tools dist build` | `Makefile`: Rezept von `.venv/.installed` (setup), `clean` | feste Namen im Checkout; `VENV` mit `override`, ein `VENV=…` vom Aufruf greift nicht. Ist `.venv` ein Link, geht nur der Link verloren (`test/_testSetup.sh`) |
| `rm -f pyproject.toml.bak` | `version.lib.sh` | feste Sicherungsdatei von `sed` |
| `rm` in den Hooks | `.githooks/pre-commit`, `.githooks/post-commit` | nur eigene Dateien aus `mktemp` |

`rm -rf -- ${_venv}` in `ensurePythonVenv` ist nur ein angezeigter Hinweis und läuft
nicht. `stopContainer` und `deploySamples` führt kein Test aus; `stopContainer` ist
einmalig mit einem nachgebauten `docker` gemessen.

[↑ Übersicht](#übersicht)
