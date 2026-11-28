#!/usr/bin/env bash
# ------------------------------------------------------------------------------
# _testMake.sh — make help, info und hints dieses Repos über make.lib.sh und
# cli.lib.sh von CLITheme, dazu das Makefile-Beispiel aus dem README
#
# Die Ausgabefunktionen selbst prüft CLITheme; hier geht es darum, wie das
# Makefile sie einbindet: BASH_ENV, CLI_LIBS, das Theme einmal je make-Lauf,
# fehlendes CLITheme und Checkout-Pfade mit $(…), die nie als Code laufen.
#
#   ./test/_testMake.sh
# ------------------------------------------------------------------------------
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# assertEquals, assertContains, … und finishTests aus dieser Arbeitskopie
. "${ROOT}/src/assert.lib.sh"
# Ein umgebendes make (make check) gibt sonst seine Flags weiter, dazu sein Theme: Ein geerbtes
# CLITHEME_EXPORT gilt im Makefile, CLI_THEME und der Zähler unten griffen dann nicht.
unset MAKEFLAGS MAKELEVEL MFLAGS CLITHEME_EXPORT
# Die Hilfe folgt der Sprache; englisch fest
unset LANGUAGE LC_ALL LC_MESSAGES
export LANG=en_US.UTF-8

work="$(mktemp -d)"
# shellcheck disable=SC2329  # per trap aufgerufen
cleanup() { command rm -rf -- "${work}"; }
trap cleanup EXIT
cd "${work}" || exit 1

# Theme über das echte clitheme mit eigenem XDG_CONFIG_HOME und XDG_CACHE_HOME
export XDG_CONFIG_HOME="${work}/config" XDG_CACHE_HOME="${work}/cache"
if ! clitheme install >/dev/null 2>&1; then
    echo "clitheme fehlt oder scheitert: pipx install git+https://github.com/MikeMitterer/python-clitheme.git" >&2
    exit 1
fi

echo
echo "make help, info und hints dieses Repos"
echo

plain() { sed $'s/\033\\[[0-9;]*m//g; s/\033(B//g'; }
help="$(make --no-print-directory -C "${ROOT}" help 2>&1 | plain)"
assertContains "  Setup" "${help}" "make help: Gruppe Setup"
# Die Kennzeichnung „— Maintainer“ ist abgeschafft (T-78): die echte Hilfe trägt sie nicht mehr
assertNotContains "— Maintainer" "${help}" "make help: keine Endung — Maintainer"
assertNotContains "awk" "$(sed -n '/^help:/,/^$/p' "${ROOT}/Makefile")" "Makefile: help ohne awk"
assertNotContains "hint_row" "$(cat "${ROOT}/Makefile")" "Makefile: hints ohne hint_row"
assertNotContains "DEV_MAKE" "$(cat "${ROOT}/Makefile")" "Makefile: ohne MakeLib (DEV_MAKE)"
assertNotContains "clitheme export --make" "$(cat "${ROOT}/Makefile")" "Makefile: kein Theme-Include, die Farben kommen über cli.lib.sh von CLITheme"
assertNotContains "BASH_LIBS}/make.lib.sh" "$(cat "${ROOT}/Makefile")" "Makefile: keine make.lib.sh aus BashLib"
# Rezept eines Targets aus dem Makefile dieses Repos
recipe() { sed -n "/^${1}:/,/^\$/p" "${ROOT}/Makefile"; }
for target in help info hints; do
    assertNotContains "\\" "$(recipe "${target}")" "Makefile: ${target} ohne \\-Verkettung, eine Rezeptzeile je Ausgabezeile"
done
assertContains "showMakeTargets" "$(recipe help)" "Makefile: help mit showMakeTargets"
assertContains "readProjectVersion" "$(recipe help)" "Makefile: Version im Kopf von help über readProjectVersion"
assertContains "printThemeValue" "$(recipe info)" "Makefile: info über printThemeValue"
assertContains "printThemeHeading" "$(recipe hints)" "Makefile: hints über printThemeHeading"
assertNotContains "showMakeHints" "$(cat "${ROOT}/Makefile")" "Makefile: ohne showMakeHints"
# BASH_ENV nur für die Anzeige-Targets, als Verweis auf CLI_LIBS: Bash wertet den Wert aus
# shellcheck disable=SC2016  # Make-Text, wörtlich
assertEquals 'help info hints: export BASH_ENV := $${CLI_LIBS:+$${CLI_LIBS}/make.lib.sh}' \
    "$(grep -E 'BASH_ENV' "${ROOT}/Makefile" | grep -v '^#' | grep -v 'env -u BASH_ENV')" \
    "Makefile: BASH_ENV nur für help, info und hints, make.lib.sh von CLITheme über \${CLI_LIBS}"
# Ohne CLITheme (keine cli.lib.sh): make help richtet über make setup ein; fehlt auch der
# Starter devtools, bricht es mit beiden Meldungen ab, statt farblos weiterzumachen. In einer
# Kopie ohne .tools/ (dort legt make setup CLITheme ab, und das Makefile stellt es vor den
# PATH), mit einem PATH ohne clitheme, clilib-path und devtools (isolated-path.sh).
. "${ROOT}/test/isolated-path.sh"
noThemeRepo="${work}/no-theme-repo"
mkdir -p "${noThemeRepo}"
cp "${ROOT}/Makefile" "${ROOT}/.dev-tools.conf.sh" "${ROOT}/pyproject.toml" "${noThemeRepo}/"
ln -s "${ROOT}/src" "${noThemeRepo}/src"
noThemePath="$(isolatedPath "${work}/no-theme-bin" "clitheme clilib-path devtools" bash make)" || exit 1
requireMissing "${noThemeRepo}/.tools/bin:${noThemePath}" clitheme clilib-path devtools
rc=0
nocolor="$(env -u CLI_LIBS -u CLITHEME_EXPORT PATH="${noThemePath}" make --no-print-directory -C "${noThemeRepo}" help 2>&1)" || rc=$?
assertEquals "2" "${rc}" "make help ohne CLITheme und devtools: Exit 2 (Make-Fehler)"
assertContains "✗ devtools fehlt" "${nocolor}" "make help ohne CLITheme: make setup nennt den fehlenden Starter"
assertContains "✗ CLITheme fehlt auch nach make setup" "${nocolor}" "make help ohne CLITheme: Abbruch mit Grund"
assertNotContains "Project:" "${nocolor}" "make help ohne CLITheme: keine Hilfe ohne Theme-Ausgabe"
# Echte Libs von CLITheme für die Kopien unten: clilib-path aus dem PATH (make test: .tools/bin)
realClilibPath="$(command -v clilib-path)" || { echo "clilib-path fehlt: make setup" >&2; exit 1; }
assertEquals "" "$(grep -E '\{(major|minor|patch|version)\}' <<< "${help}")" "make help: keine Platzhalter"
# Andere Targets laden make.lib.sh nicht über BASH_ENV
# shellcheck disable=SC2016  # Make-Text, wörtlich
printf 'include %s\nshow-env:\n\t@printf "[%%s]" "$${BASH_ENV-}"\n' "${ROOT}/Makefile" > "${work}/env.mk"
assertEquals "[]" "$(make -s -C "${ROOT}" -f "${work}/env.mk" show-env 2>/dev/null)" "anderes Target: kein BASH_ENV"
# PYTHON aus der Umgebung (make test-package) erreicht die Rezepte unverändert; make build
# nimmt trotzdem das Python der .venv
# shellcheck disable=SC2016  # Make-Text, wörtlich
printf 'include %s\nshow-python:\n\t@printf "[%%s]" "$${PYTHON-}"\n' "${ROOT}/Makefile" > "${work}/python.mk"
assertEquals "[${work}/py/python3]" "$(PYTHON="${work}/py/python3" make -s -C "${ROOT}" -f "${work}/python.mk" show-python 2>/dev/null)" \
    "PYTHON aus der Umgebung: im Rezept unverändert"
build="$(PYTHON="${work}/py/python3" make -n --no-print-directory -C "${ROOT}" build 2>/dev/null)"
assertContains ".venv/bin/python -m build" "${build}" "PYTHON aus der Umgebung: make build nimmt das Python der .venv"
assertNotContains "${work}/py/python3" "${build}" "PYTHON aus der Umgebung: make build nimmt es nicht"
info="$(make --no-print-directory -C "${ROOT}" info 2>&1 | plain)"
assertContains "BASH_LIBS              ${ROOT}/src" "${info}" "make info: Zeile BASH_LIBS"
assertContains "VERSION                $(cd "${ROOT}" && BASH_LIBS="${ROOT}/src" bash -c '. src/version.lib.sh; readProjectVersion')" "${info}" "make info: Zeile VERSION"
assertContains "PACKAGE                mmit-bashlib" "${info}" "make info: Zeile PACKAGE"
# Theme einmal je make-Lauf, nicht je Rezeptzeile: make info (11 Zeilen) ruft clitheme
# export --bash höchstens zweimal auf (Make ab 4.4 lädt BASH_ENV auch in $(shell) des
# Merkers); ein anderes CLI_THEME gilt beim nächsten Lauf. Der Zähler läuft unter
# /bin/sh: Eine Bash läse über BASH_ENV make.lib.sh ein (L-220). Das Makefile
# stellt .tools/bin des Checkouts vor den PATH; der Zähler liegt darum in .tools/bin einer
# Kopie mit Makefile, Werkzeug-Tags, pyproject.toml und src dieses Checkouts.
counted="${work}/counted"
mkdir -p "${counted}/.tools/bin"
cp "${ROOT}/Makefile" "${ROOT}/.dev-tools.conf.sh" "${ROOT}/pyproject.toml" "${counted}/"
ln -s "${ROOT}/src" "${counted}/src"
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> %q\nexec %q "$@"\n' "${work}/calls" "$(command -v clitheme)" \
    > "${counted}/.tools/bin/clitheme"
chmod +x "${counted}/.tools/bin/clitheme"
ln -s "${realClilibPath}" "${counted}/.tools/bin/clilib-path"
# Für das README-Beispiel ohne .tools/: derselbe Zähler über PATH
ln -s "${counted}/.tools/bin" "${work}/count-bin"
for theme in mono classic; do
    : > "${work}/calls"
    info="$(env CLI_THEME="${theme}" make --no-print-directory -C "${counted}" info 2>&1 | plain)"
    calls="$(grep -cx 'export --bash' "${work}/calls")"
    assertEquals "ja" "$( (( calls >= 1 && calls <= 2 )) && echo ja || echo "nein: ${calls}")" \
        "make info mit ${theme}: clitheme export einmal je Lauf, nicht je Zeile"
    assertContains "$(printf '%-23s%s' THEME "${theme}")" "${info}" "make info: Zeile THEME zeigt ${theme}"
done
assertContains "--question \$(SETUP_STAMPS)" "$(sed -n '/^require-setup:/,/^$/p' "${ROOT}/Makefile")" "Makefile: require-setup fragt make nach den Stempeln, ohne Bash-Lib"
# precheck meldet ein fehlendes BASH_LIBS auf stderr, stdout bleibt leer
rc=0
stdout="$(make --no-print-directory -C "${ROOT}" precheck BASH_LIBS="${work}/nirgends" 2>"${work}/precheck.err")" || rc=$?
assertEquals "2" "${rc}" "make precheck ohne BashLib: Exit 2 (Make-Fehler)"
assertEquals "" "${stdout}" "make precheck ohne BashLib: stdout leer"
assertContains "BASH_LIBS" "$(cat "${work}/precheck.err")" "make precheck ohne BashLib: Meldung auf stderr"
hints="$(make --no-print-directory -C "${ROOT}" hints 2>&1 | plain)"
assertContains "Arbeitskopie" "${hints}" "make hints: Zeile Arbeitskopie"
assertContains "pipx install -e '${ROOT}'" "${hints}" "make hints: Arbeitskopie mit absolutem Pfad"
assertContains "  Links" "${hints}" "make hints: Überschrift Links"
assertContains "export BASH_LIBS=\$(bashlib-path)" "${hints}" "make hints: \$(…) im Wert wörtlich"
first="$(grep -E '^ +1\. Setup ' <<< "${hints}")"
second="$(grep -E '^ +2\. Prüfen ' <<< "${hints}")"
assertEquals "${#first}" "${#second}" "make hints: Umlaut-Beschriftung bündig"

# Das Makefile dieses Repos in einem Ordner mit $(…) im Namen: Der Checkout-Pfad wird
# weder Make- noch Shell-Code, auch nicht in den erst bei Bedarf gelesenen PACKAGE_*.
hostile_dir="${work}/x\$(shell touch pwned) \$(uname)"
mkdir -p "${hostile_dir}"
( cd "${ROOT}" && git ls-files -z | tar --null -T - -cf - ) | tar -xf - -C "${hostile_dir}"
# Ohne .tools/ startet require-cli-libs make setup in einem zweiten make; das erbt PATH,
# CLI_LIBS und CLITHEME_EXPORT mit dem Checkout-Pfad. Ein scheiternder Starter hält es kurz.
mkdir -p "${work}/failing-devtools"
printf '#!/bin/sh\nexit 1\n' > "${work}/failing-devtools/devtools"
chmod +x "${work}/failing-devtools/devtools"
env -u CLITHEME_EXPORT CLI_LIBS="${hostile_dir}/libs" PATH="${work}/failing-devtools:${PATH}" \
    make --no-print-directory -C "${hostile_dir}" require-cli-libs >/dev/null 2>&1
assertEquals "" "$(ls -d "${hostile_dir}/pwned" "${work}/pwned" 2>/dev/null)" "Ordner mit \$(shell touch …): make setup aus require-cli-libs führt nichts aus"
mkdir -p "${hostile_dir}/.tools/bin"
ln -s "${realClilibPath}" "${hostile_dir}/.tools/bin/clilib-path"
info="$(env XDG_CONFIG_HOME="${work}/config" make --no-print-directory -C "${hostile_dir}" info 2>&1 | plain)"
assertEquals "" "$(ls -d "${hostile_dir}/pwned" "${work}/pwned" 2>/dev/null)" "Ordner mit \$(shell touch …): nichts ausgeführt"
assertContains "PACKAGE                mmit-bashlib" "${info}" "Ordner mit \$(…): PACKAGE aus pyproject.toml gelesen"
hints="$(env XDG_CONFIG_HOME="${work}/config" make --no-print-directory -C "${hostile_dir}" hints 2>&1 | plain)"
assertContains "mmit-bashlib (Befehl bashlib)" "${hints}" "Ordner mit \$(…): make hints nennt Paket und Befehl"
assertEquals "" "$(ls -d "${hostile_dir}/pwned" "${work}/pwned" 2>/dev/null)" "Ordner mit \$(shell touch …): auch make hints führt nichts aus"

echo
echo "Minimal-Makefile aus dem README in einem Ordner it's \$(uname)"
echo

folder="${work}/it's \$(uname)"
mkdir -p "${folder}"
# Das Beispiel zeigt nur die Ausgaberezepte; davor ein Kopf wie der Standard-Header von
# makefile-conventions (Werte von außen nur über die Umgebung, geerbte unausgewertet)
cat > "${folder}/Makefile" <<'EOF'
SHELL := bash
WORKSPACE    := $(CURDIR)
WORKSPACE_SQ := '$(subst ','\'',$(WORKSPACE))'
PROJECT_NAME := $(shell basename -- $(WORKSPACE_SQ))
ifndef CLI_LIBS
CLI_LIBS := $(shell clilib-path 2>/dev/null)
else
override CLI_LIBS := $(value CLI_LIBS)
endif
ifndef CLITHEME_EXPORT
CLITHEME_EXPORT := $(shell clitheme export --bash 2>/dev/null)
else
override CLITHEME_EXPORT := $(value CLITHEME_EXPORT)
endif
export WORKSPACE_SQ PROJECT_NAME CLI_LIBS CLITHEME_EXPORT
EOF
awk '/^```makefile$/ { block = ""; inside = 1; next } inside && /^```$/ { inside = 0; if (block ~ /showMakeTargets/) print block; next } inside { block = block $0 "\n" }' \
    "${ROOT}/README.md" >> "${folder}/Makefile"
assertContains "showMakeTargets" "$(cat "${folder}/Makefile")" "Beispiel aus der Doku gefunden"
rc=0
help="$(env XDG_CONFIG_HOME="${work}/config" BASH_LIBS="${ROOT}/src" make -s -C "${folder}" help 2>"${work}/err")" || rc=$?
assertEquals "0" "${rc}" "Beispiel: make help Exit 0"
assertEquals "" "$(cat "${work}/err")" "Beispiel: make help ohne stderr"
assertContains "Show this help" "${help}" "Beispiel: help über showMakeTargets"
assertContains "Project: it's \$(uname)" "${help}" "Beispiel: Projektname aus dem Ordner, wörtlich"
: > "${work}/calls"
hints="$(env XDG_CONFIG_HOME="${work}/config" BASH_LIBS="${ROOT}/src" PATH="${work}/count-bin:${PATH}" \
    make -s -C "${folder}" hints 2>&1)"
calls="$(grep -cx 'export --bash' "${work}/calls")"
assertEquals "ja" "$( (( calls >= 1 && calls <= 2 )) && echo ja || echo "nein: ${calls}")" \
    "Beispiel: make hints ruft clitheme export einmal je Lauf auf, nicht je Zeile"
# make -C liefert den physischen Pfad; WORKSPACE_SQ quotet den Apostroph als '\''
physical="$(cd "${folder}" && pwd -P)"
assertContains "pipx install -e '${physical//\'/\'\\\'\'}'" "${hints}" "Beispiel: Pfad mit Apostroph und \$(…) wörtlich"
# BASH_LIBS in einem Ordner mit $(…): BASH_ENV verweist nur auf die Variable, nichts läuft
libs="${work}/libs \$(touch ${work}/ausgefuehrt)"
mkdir -p "${libs}"
cp -R "${ROOT}/src/." "${libs}/"
rc=0
help="$(env XDG_CONFIG_HOME="${work}/config" BASH_LIBS="${libs}" make -s -C "${folder}" help 2>&1)" || rc=$?
assertEquals "0" "${rc}" "Beispiel: BASH_LIBS mit \$(…) im Pfad, make help Exit 0"
assertContains "Show this help" "${help}" "Beispiel: BASH_LIBS mit \$(…) im Pfad, Hilfe da"
created=""
for entry in "${work}"/*; do
    case "${entry##*/}" in config|cache|err|setup|setup.*|project|version.out|count-bin|no-theme-bin|no-theme-repo|counted|calls|failing-devtools|defaults-*|precheck.err|"it's"*|"libs "*|"x\$(shell"*|*.mk|Makefile) ;; *) created+="${entry##*/} " ;; esac
done
assertEquals "" "${created}" "nichts aus dem Pfad ausgeführt"

finishTests
