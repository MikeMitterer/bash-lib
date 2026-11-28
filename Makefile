# Makefile — BashLib
#
# Aufbau nach makefile-conventions. BashLib ist selbst die Bibliothek: Tests
# und Versionierung nehmen immer src/ dieses Checkouts, nicht BASH_LIBS aus
# der Umgebung. In einem Worktree prüft make test also genau diesen Stand.

SHELL := bash

.DEFAULT_GOAL := help

# MSG für make tag-* unausgewertet übernehmen, vor dem ersten $(shell …): Make
# exportiert Variablen von der Kommandozeile und wertet sie dabei aus, aus $HOME
# würde OME und $(shell …) liefe. Im Rezept nur als "$${MSG:-}".
override MSG := $(value MSG)
export MSG

WORKSPACE    := $(CURDIR)
WORKSPACE_SQ := '$(subst ','\'',$(WORKSPACE))'
PROJECT_NAME := $(shell basename -- $(WORKSPACE_SQ))
# Mit = wie im Standard-Header (makefile-conventions), aber fest src/ dieses Checkouts statt
# .tools/bin/bashlib-path: BashLib ist hier immer da, require-bash-libs braucht es nicht.
BASH_LIBS     = $(WORKSPACE)/src
# Werte von außen nur über die Umgebung in Rezepte geben ("$${VAR}")
export WORKSPACE WORKSPACE_SQ PROJECT_NAME BASH_LIBS

# Release-Tags und Quellen der Werkzeuge (ProjectTools, CLITheme) und von DevTools selbst stehen
# nur in .dev-tools.conf.sh. Aufgerufen wird das einmal je Rechner installierte devtools
# (Starter); es gibt an DEVTOOLS_TAG weiter, wenn dieser abweicht (Konzept DevTools T-20). Mit
# --project installiert und prüft es die Werkzeuge in .tools/ dieses Checkouts.
include .dev-tools.conf.sh
# Ohne die Git-Variablen eines Hooks (make docs-check im pre-commit): pip und pipx schrieben
# sonst in den Index dieses Repositorys.
DEV_TOOLS := env -u GIT_INDEX_FILE -u GIT_DIR -u GIT_WORK_TREE devtools --project
# Bricht ab, wenn der Starter fehlt, und nennt seinen Installationsbefehl mit Quelle und Tag aus
# .dev-tools.conf.sh. Im Rezept vor jedem Aufruf von devtools: @$(REQUIRE_STARTER) && …
# Bewusst ohne printThemeStatus: setup ruft es auf, bevor CLITheme in .tools/ liegt.
REQUIRE_STARTER = command -v devtools >/dev/null || { printf '  ✗ devtools fehlt\n       %s\n' \
	"pipx install '$(DEVTOOLS_SOURCE)@$(DEVTOOLS_TAG)'" >&2; exit 1; }
# Werkzeuge aus .tools/ im Checkout (make setup) vorn im PATH; ein global installiertes
# ProjectTools oder clitheme zählt nicht. Den geerbten PATH mit $(value …): Ein make setup aus
# einem Target (require-cli-libs, require-tools) erbt ihn samt .tools/bin dieses Checkouts, und
# ein $(…) im Checkout-Pfad liefe sonst als Make-Code.
export PATH := $(WORKSPACE)/.tools/bin:$(value PATH)
# Bash-Libs von CLITheme (cli.lib.sh): ein gesetztes CLI_LIBS, sonst die aus .tools/; ein global
# installiertes zählt nicht. Mit = statt := wie im Standard-Header (makefile-conventions), damit
# ein Target nach require-cli-libs (make setup) die Libs im selben Lauf sieht. Geerbt (auch
# vom make, das make setup startet) unausgewertet, aus demselben Grund wie PATH.
ifndef CLI_LIBS
CLI_LIBS = $(shell $(WORKSPACE_SQ)/.tools/bin/clilib-path 2>/dev/null)
else
override CLI_LIBS := $(value CLI_LIBS)
endif
export CLI_LIBS
# Theme einmal je make-Lauf statt je Rezeptzeile; ein geerbter Export gilt, unausgewertet wie
# CLI_LIBS (er enthält den Pfad der Theme-Datei).
ifndef CLITHEME_EXPORT
CLITHEME_EXPORT := $(shell $(WORKSPACE_SQ)/.tools/bin/clitheme export --bash 2>/dev/null)
else
override CLITHEME_EXPORT := $(value CLITHEME_EXPORT)
endif
export CLITHEME_EXPORT

# Entwicklungs-venv für make build (python -m build). BashLib hat keine Laufzeit-Abhängigkeiten;
# PYTHON_BOOTSTRAP=… überschreibt den Interpreter, als Wert von außen nur über die Umgebung.
PYTHON_BOOTSTRAP ?= python3
export PYTHON_BOOTSTRAP
# Mit override: Ein VENV=… vom Aufruf lenkte rm -rf beim Neubau sonst auf einen anderen Ordner.
override VENV := .venv
# Nicht PYTHON: Das wählt aus der Umgebung den Interpreter für make test-package.
VENV_PYTHON  := $(VENV)/bin/python
VENV_STAMP   := $(VENV)/.installed
SETUP_STAMPS := $(VENV_STAMP)

# Abhängigkeiten aus pyproject.toml ohne Version als eigener Stempel (makefile-conventions,
# Einrichtungsstempel): devtools tstamp schreibt ihn nur, wenn sie sich ändern; ein Release
# macht die Einrichtung so nicht veraltet. Beim Einlesen, damit make -q (require-setup) den
# neuen Stand sieht.
DEPENDENCIES := $(VENV)/.dependencies
$(shell devtools tstamp $(DEPENDENCIES) pyproject.toml 2>/dev/null)

# ─── Hilfe ───────────────────────────────────────────────────────────────────

# Liste der Makefiles unausgewertet über die Umgebung (siehe Standard-Header)
export HELP_FILES = $(value MAKEFILE_LIST)

# make.lib.sh von CLITheme (samt cli.lib.sh) in jeder Rezeptzeile; so steht jede Ausgabezeile
# als eigener Befehl da. Bash wertet BASH_ENV aus: darum der Verweis auf CLI_LIBS statt des
# Pfads, ein $(…) im Checkout-Pfad bleibt Text. Leer, solange CLITheme in .tools/ fehlt.
help info hints: export BASH_ENV := $${CLI_LIBS:+$${CLI_LIBS}/make.lib.sh}
help info hints: require-cli-libs

# Kopf mit Projektname und Version (readProjectVersion aus version.lib.sh dieses Checkouts)
.PHONY: help
help: ## Alle verfügbaren Befehle anzeigen
	@showMakeTargets "$${PROJECT_NAME} $$(source "$${BASH_LIBS}/version.lib.sh" && readProjectVersion)" $${HELP_FILES}

# Repo-Adresse (origin als https) und letzter Release-Tag (v…, kein deploy-Tag) aus
# repo-info (ProjectTools). Die Ausgabe enthält nur erlaubte Zeichen, auch der Ersatz
# ohne Remote oder Tag. Mit = läuft repo-info nur, wenn hints die Werte braucht.
NO_REPO_INFO := repo-info fehlt (ProjectTools, siehe make hints)
REPO_URL     = $(or $(shell repo-info --url 2>/dev/null),$(NO_REPO_INFO))
RELEASE_TAG  = $(or $(shell repo-info --release-tag 2>/dev/null),$(NO_REPO_INFO))
# Python-Paket und Befehl aus pyproject.toml ([project] name, erster Eintrag in
# [project.scripts]); nur erlaubte Zeichen, sonst leer. Erst beim ersten Bedarf gelesen
# und gemerkt (wie clitheme_export), nicht bei jedem make. $$(WORKSPACE_SQ): eval liest
# seinen Text als Make-Code, der Checkout-Pfad darf erst danach eingesetzt werden.
PACKAGE_NAME = $(eval PACKAGE_NAME := $$(shell source $$(WORKSPACE_SQ)/src/version.lib.sh 2>/dev/null && readPackageName))$(PACKAGE_NAME)
# Befehle aus [project.scripts], durch Leerzeichen getrennt; der erste ist PACKAGE_CMD
PACKAGE_CMDS = $(eval PACKAGE_CMDS := $$(shell source $$(WORKSPACE_SQ)/src/version.lib.sh 2>/dev/null && readPackageCommands))$(PACKAGE_CMDS)
PACKAGE_CMD  = $(firstword $(PACKAGE_CMDS))
NO_PACKAGE   := nicht lesbar (pyproject.toml, [project] name)
PACKAGE      = $(or $(PACKAGE_NAME),$(NO_PACKAGE))

# Den Werkzeugstand gibt devtools status je Werkzeug als Name und Wert aus; printThemeValue
# stellt ihn in dieselben Spalten wie die Werte darüber.
TOOLS_STATUS = $(DEV_TOOLS) status 2>/dev/null | while read -r name value; do \
	[[ -z "$$name" ]] || printThemeValue "$$name" "$$value"; done

.PHONY: info
info: ## Umgebungsvariablen anzeigen
	@echo
	@printThemeValue PROJECT_NAME "$${PROJECT_NAME}"
	@printThemeValue WORKSPACE    "$${WORKSPACE}"
	@printThemeValue BASH_LIBS    "$${BASH_LIBS}"
	@printThemeValue CLI_LIBS     "$${CLI_LIBS}"
	@printThemeValue PACKAGE      '$(PACKAGE)'
	@printThemeValue VERSION      "$$(source "$${BASH_LIBS}/version.lib.sh" && readProjectVersion 2>/dev/null || echo 'keine Versionsdatei')"
	@printThemeValue THEME        "$${THEME_NAME:-ohne clitheme (clitheme export)}"
	@echo
	@set -o pipefail; $(TOOLS_STATUS) || printThemeValue "Werkzeugstand" "nicht abrufbar: devtools fehlt (make setup nennt den Installationsbefehl)"
	@echo

# Die Make-Werte in den Zeilen sind oben auf erlaubte Zeichen geprüft.
.PHONY: hints
hints: ## Nützliche Links und Hinweise anzeigen
	@printThemeHeading "Alltag"
	@printThemeValue   "Neuer Checkout" "make setup"
	@printThemeValue   "Vor dem Commit" "make check"
	@printThemeHeading "BashLib in anderen Projekten"
	@printThemeValue   "Paket"          '$(PACKAGE)$(if $(PACKAGE_CMD), (Befehl $(PACKAGE_CMD)))'
	@printThemeValue   "Im Projekt"     "BASHLIB_* in .dev-tools.conf.sh, dann make setup"
	@printThemeValue   "Ohne Klon"      "$(if $(filter https://%,$(REPO_URL)),pipx install 'git+$(REPO_URL).git@$(RELEASE_TAG)',$(REPO_URL))"
	@printThemeValue   "Arbeitskopie"   "pipx install -e $${WORKSPACE_SQ}"
	@printThemeValue   "Umgebung"       'export BASH_LIBS=$$(bashlib-path)'
	@printThemeHeading "ProjectTools (docs-check, status, changelog, tag-version)"
	@printThemeValue   "Einrichten"     "make setup"
	@printThemeHeading "CLITheme (Farben und Abstände der Ausgabe)"
	@printThemeValue   "Einrichten"     "make setup"
	@printThemeValue   "Themes anlegen" "make install (ruft clitheme install)"
	@printThemeValue   "Auswahl"        "export CLI_THEME=ocean"
	@printThemeHeading "Links"
	@printThemeValue   "Repository"     '$(REPO_URL)'
	@echo

# ─── Werkzeuge ───────────────────────────────────────────────────────────────

# Ohne `##`: Fehlt CLITheme in .tools/ (cli.lib.sh über clilib-path), läuft einmal make setup.
# Vorbedingung jedes Targets, das über cli.lib.sh ausgibt. Bewusst ohne printThemeStatus: Gerade
# die fehlt dann; make setup ohne das BASH_ENV von help, info und hints.
.PHONY: require-cli-libs
require-cli-libs:
	@test -r "$${CLI_LIBS}/cli.lib.sh" || { \
		env -u BASH_ENV $(MAKE) --no-print-directory setup && \
		test -r "$$("$${WORKSPACE}/.tools/bin/clilib-path")/cli.lib.sh"; } || { \
		echo "  ✗ CLITheme fehlt auch nach make setup (.tools/bin/clilib-path)" >&2; exit 1; }

# Ohne `##`: verlangt ProjectTools in .tools/ in der Version aus .dev-tools.conf.sh. Fehlt es
# oder ist es zu alt, läuft einmal make setup; reicht das nicht (etwa ein zu alter Tag in
# .dev-tools.conf.sh), nennt devtools den Grund.
.PHONY: require-tools
require-tools:
	@$(REQUIRE_STARTER) && { $(DEV_TOOLS) check projecttools >/dev/null 2>&1 || \
		{ $(MAKE) --no-print-directory setup && $(DEV_TOOLS) check projecttools; }; }

# ─── Setup ───────────────────────────────────────────────────────────────────

##@ Setup

# Installiert diese Arbeitskopie editierbar mit pipx: die Befehle aus script-files (bin/) zeigen
# danach auf src/ dieses Checkouts. pipx läuft mit --quiet, seine Meldungen stehen nur bei einem
# Fehler da. BashLib hat keine Abhängigkeiten aus Git und braucht darum kein devtools exec.
# Danach legt clitheme install fehlende Theme-Dateien für den User an und nennt sie; vorhandene
# bleiben.
# require-main-checkout ist die einzige Vorbedingung; require-cli-libs (bei Bedarf make setup) läuft
# erst danach als eigene Rezeptzeile, sonst richtete make -j einen Worktree parallel zum Abbruch
# ein. Die Statuszeile findet CLITheme darum über clitheme.lib.sh: Die Umgebung des Rezepts steht
# schon vor require-cli-libs fest.
.PHONY: install
install: require-main-checkout ## Befehle aus dieser Arbeitskopie (pipx, editierbar) und CLI-Themes
	@$(MAKE) --no-print-directory -s require-cli-libs
	@source "$${BASH_LIBS}/apps.lib.sh" && requireCommand pipx "https://pipx.pypa.io"
	@pipx install --force --quiet --editable "$${WORKSPACE}"
	@source "$${BASH_LIBS}/clitheme.lib.sh" && printThemeStatus "✓" "$(PACKAGE_CMDS) aus $${WORKSPACE}" OK
	@clitheme install

# Ohne `##`: install nur im Hauptcheckout (makefile-conventions, install und uninstall). pipx merkt
# sich den Ordner, ein Worktree verschwindet nach dem Aufräumen; dort steht der Befehl für den
# Hauptcheckout da, bevor irgendetwas eingerichtet wird.
.PHONY: require-main-checkout
require-main-checkout:
	@main=$$(git rev-parse --path-format=absolute --git-common-dir); \
	if [[ "$$(git rev-parse --path-format=absolute --git-dir)" != "$$main" ]]; then \
		echo "  ✗ make install nur im Hauptcheckout, nicht in einem Worktree:" >&2; \
		printf '    make -C %q install\n' "$${main%/.git}" >&2; exit 1; fi

# Gegenstück zu install: entfernt das Paket aus pyproject.toml mit pipx; ist es nicht installiert,
# sagt es das. Die CLI-Themes bleiben; sie gehören clitheme und anderen Werkzeugen.
.PHONY: uninstall
uninstall: require-cli-libs ## Befehle von make install entfernen (pipx)
	@source "$${BASH_LIBS}/apps.lib.sh" && requireCommand pipx "https://pipx.pypa.io"
	@source "$${CLI_LIBS}/cli.lib.sh" && if pipx list --short 2>/dev/null | grep -q '^$(PACKAGE_NAME) '; then \
		pipx uninstall --quiet '$(PACKAGE_NAME)' && printThemeStatus "✓" "$(PACKAGE_NAME) entfernt" OK; \
		else printThemeStatus "–" "$(PACKAGE_NAME) nicht installiert" OK; fi

# Der einzige Einrichtungsweg, auch für agent-lessons (worktree_setup); wiederholbar und ohne
# Rückfrage. Die Tests brauchen Bash, Git und python3 (Pseudoterminal). setup bringt zuerst
# ProjectTools und CLITheme mit den Tags aus .dev-tools.conf.sh nach .tools/, legt dann die .venv
# an und aktiviert die versionierten Git-Hooks. Die Stempel baut ein zweites make in einer eigenen
# Rezeptzeile: So laufen sie erst nach devtools install, auch mit make -j. Die Umgebung des Rezepts
# steht schon vor devtools install fest (CLI_LIBS leer im frischen Checkout); die letzte Zeile
# findet CLITheme darum über clitheme.lib.sh (clilib-path aus .tools/bin im PATH). Außerhalb des
# Checkouts ändert setup nur Paket-Caches und core.hooksPath; die Theme-Dateien des Users legt
# make install an.
.PHONY: setup
setup: ## Bereit zum Entwickeln: Git-Hooks, .venv, Werkzeuge in .tools/
	@$(INSTALL_TOOLS)
	@$(MAKE) --no-print-directory -s $(SETUP_STAMPS)
	@git config core.hooksPath .githooks
	@source "$${BASH_LIBS}/clitheme.lib.sh" && printThemeStatus "✓" "Git-Hooks aus .githooks aktiv" OK

# ProjectTools und CLITheme nach .tools/, mit den Tags aus .dev-tools.conf.sh
INSTALL_TOOLS = $(REQUIRE_STARTER) && $(DEV_TOOLS) install
# CLITheme in .tools/ braucht das Stempelrezept für seine Statuszeilen (cli.lib.sh). Als
# order-only-Vorbedingung zählt nur, ob es da ist, nicht sein Alter; fehlt es, etwa bei make build
# im frischen Checkout, installiert diese Regel die Werkzeuge zuerst, auch mit make -j.
CLITHEME_TOOL := .tools/bin/clilib-path
$(CLITHEME_TOOL):
	@$(INSTALL_TOOLS)

# Stempeldatei: nur setup legt sie an. Sie hängt an den Abhängigkeiten ohne Version
# (DEPENDENCIES); ein Versionssprung in pyproject.toml macht die Einrichtung nicht veraltet.
# Sie hängt auch an .venv/bin/python: Fehlt es oder zeigt es nach einem Python-Wechsel ins
# Leere, ist die Einrichtung veraltet (makefile-conventions, Tote .venv).
# Ist die .venv ein Link oder startet ihr Python nicht, legt setup sie neu an: pip schriebe sonst
# ins Ziel des Links. rm -rf entfernt bei einem Link nur den Link, nie sein Ziel. Mit der .venv
# geht der Stempel der Abhängigkeiten; er entsteht im selben Rezept neu. Scheitert ein Schritt,
# scheitert das Rezept, ohne Paketinstallation und ohne Stempel.
$(VENV_STAMP): $(DEPENDENCIES) $(VENV_PYTHON) | $(CLITHEME_TOOL)
	@[[ ! -L $(VENV) ]] && $(VENV_PYTHON) -c '' 2>/dev/null || { \
		$(REQUIRE_STARTER) && source "$${BASH_LIBS}/apps.lib.sh" && \
		requireCommand "$${PYTHON_BOOTSTRAP}" "PYTHON_BOOTSTRAP=… überschreibt" && \
		rm -rf $(VENV) && "$${PYTHON_BOOTSTRAP}" -m venv $(VENV) && devtools tstamp $(DEPENDENCIES) pyproject.toml; }
	@source "$${CLI_LIBS}/cli.lib.sh" && { $(VENV_PYTHON) -m pip install -q --disable-pip-version-check build || { \
		printThemeStatus "✗" "build nicht installiert: Netz und Paketindex prüfen" ERR >&2; exit 1; }; }
	@touch "$@"
	@source "$${CLI_LIBS}/cli.lib.sh" && printThemeStatus "✓" "$(VENV) eingerichtet" OK

# Leere Regel: Fehlt .venv/bin/python, ist die Einrichtung veraltet, statt dass make mit „keine
# Regel“ abbricht. Mit Rezept installierte setup erst beim zweiten Aufruf (makefile-conventions).
$(VENV_PYTHON): ;

# Fehlt der Stempel (etwa ohne devtools beim Einlesen), legt diese Regel ihn an.
$(DEPENDENCIES):
	@$(REQUIRE_STARTER) && devtools tstamp "$@" pyproject.toml

# Ohne `##`: Fehlt die Einrichtung oder ist sie veraltet, läuft make setup, sonst nichts
# (Rezept aus makefile-conventions, ohne Bash-Lib). Eingerichtet wird weiter nur über setup
# (worktree_setup).
.PHONY: require-setup
require-setup:
	@$(MAKE) --no-print-directory --question $(SETUP_STAMPS) 2>/dev/null || \
		$(MAKE) --no-print-directory setup

# Setzt den Checkout zurück; make setup richtet ihn wieder ein. Die Installation beim User
# (install) und die Git-Konfiguration bleiben. Ohne CLITheme und ohne make setup, damit clean auch
# einen kaputten Checkout aufräumt; die Meldung darum bewusst ohne printThemeStatus.
.PHONY: clean
clean: ## Checkout zurücksetzen: .venv, .tools/, dist/ und build/ entfernen
	@rm -rf -- "$${WORKSPACE}/$(VENV)" "$${WORKSPACE}/.tools" "$${WORKSPACE}/dist" "$${WORKSPACE}/build"
	@echo "  ✓ Checkout zurückgesetzt, neu einrichten: make setup"

# ─── Status ──────────────────────────────────────────────────────────────────

##@ Status

.PHONY: status
status: require-tools ## Git-Status des Repos und offene Blocker-Issues
	@repo-status --show

# ─── Tests ───────────────────────────────────────────────────────────────────

##@ Tests

# Voller Prüflauf, auch für agent-lessons (integration_check: make check).
.PHONY: check
check: test ## Voller Prüflauf — Doku und alle Bash-Tests

# require-setup zuerst: Es richtet bei Bedarf ein, bevor etwas anläuft.
.PHONY: test
test: require-setup require-cli-libs require-tools docs-check-only ## Doku prüfen und Bash-Tests ausführen (test/testAll.sh)
	@./test/testAll.sh

.PHONY: docs-check
docs-check: require-setup require-tools docs-check-only ## Nutzerdoku gegen das Projekt prüfen (Links, Befehle, Begriffe)

# Ohne `##`: die Prüfung ohne Einrichtung, für test und die Kopie im pre-commit-Hook; beide
# rufen vorher require-setup und require-tools im Checkout auf.
.PHONY: docs-check-only
docs-check-only:
	@docs-check --run

# Installiert Pakete in temporäre venvs und braucht den Paketindex; deshalb
# nicht Teil von check.
.PHONY: test-package
test-package: ## BashLib als pip-Paket in temporäre venvs installieren und prüfen
	@./test/package.test.sh

# ─── Paket ───────────────────────────────────────────────────────────────────

##@ Paket

# Paket für externe User: Wheel und sdist unter dist/; devtools prüft danach die Metadaten auf
# lokale Pfade (Fehler) und ungepushte Git-Tags (Hinweis), Konzept DevTools T-20. build hängt
# an den Stempeln von setup und richtet so selbst ein, was ihm fehlt.
.PHONY: build
build: $(SETUP_STAMPS) ## Wheel und sdist für externe User unter dist/ bauen und prüfen
	@rm -rf -- "$${WORKSPACE}/dist"
	@source "$${CLI_LIBS}/cli.lib.sh" && { out=$$($(VENV_PYTHON) -m build --outdir dist . 2>&1) || { \
		printf '%s\n' "$$out" >&2; printThemeStatus "✗" "Paket nicht gebaut: Netz und Paketindex prüfen" ERR >&2; exit 1; }; }
	@$(REQUIRE_STARTER) && $(DEV_TOOLS) check-dist dist/*

# Wie ein User ohne Klon oder CI: pipx in leerem PIPX_HOME, ohne rechnerlokale Zuordnung und
# ohne GitHub (scripts/build-check.sh).
.PHONY: build-check
build-check: ## Gebautes Paket wie ein User ohne Klon installieren und aufrufen
	@./scripts/build-check.sh

# ─── Versionierung ───────────────────────────────────────────────────────────

# Nach versioning-conventions (templates/versioning.mk): Die Version steht in
# pyproject.toml; gelesen wird sie über version.lib.sh dieses Checkouts
# (readProjectVersion, im Kopf von make help), den letzten Release-Tag nennt make
# hints. Bump, Tag und Vorspulen macht tag-version (ProjectTools), das semVerBump
# aus dieser BashLib nutzt (BASH_LIBS oben); das Rezept steht am Ende des Abschnitts.

##@ Versionierung

# Ohne `##`: nicht in der Hilfe, läuft als Abhängigkeit von tag-*.
# Bewusst ohne printThemeStatus: precheck meldet gerade, dass BashLib fehlt.
.PHONY: precheck
precheck:
	@if [[ ! -r "$${BASH_LIBS:-}/version.lib.sh" ]]; then \
		echo "Achtung: 'BASH_LIBS' fehlt oder enthält keine lesbare version.lib.sh!" >&2; \
		exit 1; \
	fi

# Sprache von CHANGELOG.md, unabhängig von der Locale der Shell (changelog folgt
# sonst LANG; unter C.UTF-8 käme Englisch). Überschreiben: make … CHANGELOG_LANGUAGE=en
CHANGELOG_LANGUAGE ?= de
export CHANGELOG_LANGUAGE

.PHONY: changelog
changelog: require-tools ## CHANGELOG.md aus Tags und Commits schreiben, ohne Commit
	@LANGUAGE="$${CHANGELOG_LANGUAGE}" changelog --generate

.PHONY: tag-major tag-minor tag-patch
tag-major: ## Major-Release, inkompatibel  [MSG="..."]
tag-minor: ## Minor-Release, neue Funktion  [MSG="..."]
tag-patch: ## Patch-Release, Fehlerbehebung  [MSG="..."]

# Version heben und lokal taggen, CHANGELOG.md committen, develop vorspulen; alles nur
# lokal, veröffentlicht wird mit git push --follow-tags. Prüfung (nur auf master, develop
# nicht weiter; T-36) und Ablauf stehen nur in tag-version (ProjectTools); ein Fehler in
# einer Zeile bricht die folgenden ab. changelog nennt bei Erfolg den absoluten Pfad der
# Datei, darum ohne stdout; Fehler kommen über stderr.
# require-tools vor precheck: ohne ProjectTools bricht ein Release vor dem Bump ab,
# nicht erst nach dem Tag.
tag-major tag-minor tag-patch: require-tools precheck
	@tag-version "$(patsubst tag-%,%,$@)" --message "$${MSG:-}"
	@LANGUAGE="$${CHANGELOG_LANGUAGE}" changelog --commit >/dev/null
	@tag-version --fast-forward
