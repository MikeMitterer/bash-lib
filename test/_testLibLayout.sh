#!/usr/bin/env bash
# ------------------------------------------------------------------------------
# _testLibLayout.sh — Aufteilung der Bibliotheken: clitheme.lib.sh (bindet die
# Ausgabe im CLI-Theme aus cli.lib.sh von CLITheme ein), colors.lib.sh (Palette),
# tools.lib.sh (Allzweck-Helfer), make.lib.sh (Makefiles, nur mit der Ausgabe und
# version.lib.sh); ein Skript, das nur tools.lib.sh einbindet, findet alle
# bisherigen Funktionen außer denen aus make.lib.sh und net.lib.sh. Fehlt
# CLITheme, bricht das Einbinden mit einer Meldung samt Installationsbefehl ab.
#
#   ./test/_testLibLayout.sh
# ------------------------------------------------------------------------------
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# assertEquals, assertContains, … und finishTests aus dieser Arbeitskopie
. "${ROOT}/src/assert.lib.sh"

# Fehlende Funktionen nach dem Einbinden von $1 (Leerzeichen-getrennte Liste)
missingAfter() {
    local -r lib="$1"; shift
    BASH_LIBS="${ROOT}/src" bash -c '. "${BASH_LIBS}/$1"; shift; for name; do declare -F "$name" >/dev/null || printf "%s " "$name"; done' \
        _ "${lib}" "$@" 2>/dev/null
}

# Datei, in der die Funktion $1 definiert ist
definedIn() {
    grep -lE "^$1\(\)" "${ROOT}"/src/*.lib.sh | xargs -n1 basename | tr '\n' ' ' | sed 's/ $//'
}

# Ausgabe im CLI-Theme: nur in cli.lib.sh von CLITheme, keine in BashLib
CLI=(themeLoad themeOwn themeNotice themeStyle themePlain themeNumber themeLine themeHeading
     themeInline themeAccent themeMark printThemeHeading printThemeRow printThemeValue
     printThemeOption printThemeExample printThemeHint printThemeStatus usageLine)
MAKE=(showProjectVersion showReleaseTags)
NET=(isLocalPortOpen)
TOOLS=(trim repeat scriptToDoc logFileStatus showModuleLinks)
PALETTE=(colorGreen colorError showScriptColors showAllColors showColorsInRange)

echo
echo "Aufteilung der Bibliotheken"
echo

for name in "${CLI[@]}" showMenu; do assertEquals "" "$(definedIn "${name}")" "${name} nicht in BashLib"; done
assertEquals "no" "$([[ -e "${ROOT}/src/cli.lib.sh" ]] && echo yes || echo no)" "keine eigene cli.lib.sh"
for name in "${MAKE[@]}"; do assertEquals "make.lib.sh" "$(definedIn "${name}")" "${name} in make.lib.sh"; done
for name in "${NET[@]}"; do assertEquals "net.lib.sh" "$(definedIn "${name}")" "${name} in net.lib.sh"; done
for name in "${TOOLS[@]}"; do assertEquals "tools.lib.sh" "$(definedIn "${name}")" "${name} in tools.lib.sh"; done
for name in "${PALETTE[@]}"; do assertEquals "colors.lib.sh" "$(definedIn "${name}")" "${name} in colors.lib.sh"; done

assertEquals "" "$(missingAfter tools.lib.sh "${CLI[@]}" "${TOOLS[@]}" "${PALETTE[@]}")" \
    "nur tools.lib.sh eingebunden: Ausgabe, Allzweck-Helfer und Palette da"
assertEquals "${MAKE[*]} " "$(missingAfter tools.lib.sh "${MAKE[@]}")" \
    "nur tools.lib.sh eingebunden: Versionsanzeige nicht (make.lib.sh selbst einbinden)"
assertEquals "" "$(missingAfter make.lib.sh "${MAKE[@]}" "${CLI[@]}" readProjectVersion)" \
    "make.lib.sh eingebunden: Versionsanzeige, Ausgabe und version.lib.sh da"
# make.lib.sh lädt jede Rezeptzeile (BASH_ENV): ohne tools.lib.sh und dessen Bibliotheken
# (apps, dtime, os, logging), die beim Einbinden Programme starten
assertEquals "${TOOLS[*]} " "$(missingAfter make.lib.sh "${TOOLS[@]}")" \
    "make.lib.sh eingebunden: Allzweck-Helfer nicht (tools.lib.sh selbst einbinden)"
assertEquals "unset unset unset unset" \
    "$(BASH_LIBS="${ROOT}/src" bash -c '. "${BASH_LIBS}/make.lib.sh"; echo "${__TOOLS_LIB__:-unset} ${__APPS_LIB__:-unset} ${__DTIME_LIB__:-unset} ${__OS_LIB__:-unset}"' 2>/dev/null)" \
    "make.lib.sh eingebunden: tools, apps, dtime und os nicht geladen"
assertEquals "${NET[*]} " "$(missingAfter tools.lib.sh "${NET[@]}")" \
    "nur tools.lib.sh eingebunden: isLocalPortOpen nicht (net.lib.sh selbst einbinden)"
assertEquals "" "$(missingAfter net.lib.sh "${NET[@]}")" "net.lib.sh eingebunden: isLocalPortOpen da"
assertEquals "" "$(missingAfter clitheme.lib.sh "${CLI[@]}")" "nur clitheme.lib.sh eingebunden: Ausgabe da"
assertEquals "${PALETTE[*]} " "$(missingAfter clitheme.lib.sh "${PALETTE[@]}")" \
    "nur clitheme.lib.sh eingebunden: Palette nicht (colors.lib.sh selbst einbinden)"
assertEquals "" "$(missingAfter colors.lib.sh "${PALETTE[@]}")" "nur colors.lib.sh eingebunden: Palette da"
assertEquals '\x1B[38;5;196m' "$(BASH_LIBS="${ROOT}/src" bash -c '. "${BASH_LIBS}/colors.lib.sh"; printf "%s" "${RED}"')" \
    "nur colors.lib.sh eingebunden: Farbwert RED"
assertEquals "       opt                    Text" \
    "$(NO_COLOR=1 BASH_LIBS="${ROOT}/src" bash -c '. "${BASH_LIBS}/clitheme.lib.sh"; printThemeRow opt Text' 2>/dev/null)" \
    "nur clitheme.lib.sh eingebunden: printThemeRow im Theme"

# Nach tools.lib.sh darf ein zweites Einbinden ohne Guard nicht abbrechen
assertEquals "weiter" "$(BASH_LIBS="${ROOT}/src" bash -c 'set -e; . "${BASH_LIBS}/tools.lib.sh"
    . "${BASH_LIBS}/clitheme.lib.sh"; . "${BASH_LIBS}/make.lib.sh"; . "${BASH_LIBS}/net.lib.sh"; echo weiter' 2>&1)" \
    "clitheme, make und net nach tools.lib.sh erneut eingebunden: Skript läuft weiter"

echo
echo "Ohne CLITheme"
echo

# Ohne CLI_LIBS und ohne clilib-path im PATH; bash selbst über den vollen Pfad
. "${ROOT}/test/isolated-path.sh"
work="$(mktemp -d)"
trap 'command rm -rf -- "${work}"' EXIT
noCliTheme="$(isolatedPath "${work}/bin" "clilib-path" bash)"
requireMissing "${noCliTheme}" clilib-path
expected="  ✗ CLITheme fehlt: keine cli.lib.sh unter CLI_LIBS oder clilib-path"$'\n'"       pipx install git+https://github.com/MikeMitterer/python-clitheme.git"
for lib in clitheme.lib.sh tools.lib.sh apps.lib.sh make.lib.sh; do
    rc=0
    # shellcheck disable=SC2016  # der Ausdruck läuft erst in der inneren Bash
    err="$(env -u CLI_LIBS PATH="${noCliTheme}" BASH_LIBS="${ROOT}/src" bash -c '. "${BASH_LIBS}/$1"; echo weiter' _ "${lib}" 2>&1)" || rc=$?
    assertEquals "1" "${rc}" "${lib} ohne CLITheme: Exit 1"
    assertEquals "${expected}" "${err}" "${lib} ohne CLITheme: eine Meldung mit Installationsbefehl, Skript endet"
done

echo
echo "Makefile mit BASH_ENV auf make.lib.sh"
echo

# Wie in Makefiles nach der bisherigen Konvention: BASH_ENV lädt make.lib.sh in jede Bash,
# CLI_LIBS fehlt. clitheme.lib.sh sucht dann über clilib-path, selbst ein Bash-Skript; das darf
# make.lib.sh nicht erneut laden, sonst startet jede Bash die nächste. Prozesse begrenzt, damit
# ein Fehler nur diesen Test trifft.
mkdir -p "${work}/bash-env"
printf 'SHELL := bash\nexport BASH_LIBS := %s/src\nhelp: export BASH_ENV := $${BASH_LIBS}/make.lib.sh\nhelp:\n\t@printThemeValue Wert abc\n' \
    "${ROOT}" > "${work}/bash-env/Makefile"
running="$(ps -u "$(id -u)" -o pid= | wc -l)"
rc=0
out="$( (ulimit -u $(( running + 150 )); env -u CLI_LIBS NO_COLOR=1 timeout 20 make -s -C "${work}/bash-env" help) 2>&1)" || rc=$?
assertEquals "0" "${rc}" "BASH_ENV auf make.lib.sh ohne CLI_LIBS: make help endet mit Exit 0"
assertEquals "       Wert                   abc" "${out}" "BASH_ENV auf make.lib.sh ohne CLI_LIBS: Ausgabe aus cli.lib.sh von CLITheme"

finishTests
