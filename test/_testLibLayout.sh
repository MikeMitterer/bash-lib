#!/usr/bin/env bash
# ------------------------------------------------------------------------------
# _testLibLayout.sh — Aufteilung der Bibliotheken: clitheme.lib.sh (bindet die
# Ausgabe im CLI-Theme aus cli.lib.sh von CLITheme ein), colors.lib.sh (Palette),
# tools.lib.sh (Allzweck-Helfer); ein Skript, das nur tools.lib.sh einbindet, findet
# alle bisherigen Funktionen außer denen aus net.lib.sh. make.lib.sh und die
# Make-Funktionen gibt es nicht mehr. Fehlt CLITheme, bricht das Einbinden mit einer
# Meldung samt Installationsbefehl ab.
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
# Aus make.lib.sh, die es nicht mehr gibt: die Hilfe kommt aus make.lib.sh von CLITheme
MAKE=(showMakeHeader showMakeTargets printMakeHeading printMakeValue makeFill requireMakeSetup
      installEditablePackage uninstallPackage installCliThemes showProjectVersion showReleaseTags)
NET=(isLocalPortOpen)
TOOLS=(trim repeat scriptToDoc logFileStatus showModuleLinks)
PALETTE=(colorGreen colorError showScriptColors showAllColors showColorsInRange)

echo
echo "Aufteilung der Bibliotheken"
echo

for name in "${CLI[@]}" showMenu; do assertEquals "" "$(definedIn "${name}")" "${name} nicht in BashLib"; done
assertEquals "no" "$([[ -e "${ROOT}/src/cli.lib.sh" ]] && echo yes || echo no)" "keine eigene cli.lib.sh"
for name in "${MAKE[@]}"; do assertEquals "" "$(definedIn "${name}")" "${name} nicht in BashLib"; done
assertEquals "no" "$([[ -e "${ROOT}/src/make.lib.sh" ]] && echo yes || echo no)" "keine make.lib.sh"
for name in "${NET[@]}"; do assertEquals "net.lib.sh" "$(definedIn "${name}")" "${name} in net.lib.sh"; done
for name in "${TOOLS[@]}"; do assertEquals "tools.lib.sh" "$(definedIn "${name}")" "${name} in tools.lib.sh"; done
for name in "${PALETTE[@]}"; do assertEquals "colors.lib.sh" "$(definedIn "${name}")" "${name} in colors.lib.sh"; done

assertEquals "" "$(missingAfter tools.lib.sh "${CLI[@]}" "${TOOLS[@]}" "${PALETTE[@]}")" \
    "nur tools.lib.sh eingebunden: Ausgabe, Allzweck-Helfer und Palette da"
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
    . "${BASH_LIBS}/clitheme.lib.sh"; . "${BASH_LIBS}/net.lib.sh"; echo weiter' 2>&1)" \
    "clitheme und net nach tools.lib.sh erneut eingebunden: Skript läuft weiter"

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
# Mit set -e darf schon die Suche nach clilib-path das Skript nicht stumm beenden
for options in "set +e" "set -euo pipefail"; do
    for lib in clitheme.lib.sh tools.lib.sh apps.lib.sh; do
        rc=0
        # Nur stderr: Liefe das Skript weiter, endete es mit Exit 0
        # shellcheck disable=SC2016  # der Ausdruck läuft erst in der inneren Bash
        err="$(env -u CLI_LIBS PATH="${noCliTheme}" BASH_LIBS="${ROOT}/src" bash -c "${options}"'; . "${BASH_LIBS}/$1"; exit 0' _ "${lib}" 2>&1 >/dev/null)" || rc=$?
        assertEquals "1" "${rc}" "${lib} ohne CLITheme (${options}): Exit 1"
        assertEquals "${expected}" "${err}" "${lib} ohne CLITheme (${options}): eine Meldung mit Installationsbefehl auf stderr"
    done
done

echo
echo "Makefile mit BASH_ENV auf clitheme.lib.sh"
echo

# BASH_ENV lädt eine Bibliothek mit clitheme.lib.sh in jede Bash (wie früher make.lib.sh in
# Makefiles), CLI_LIBS fehlt. clitheme.lib.sh sucht dann über clilib-path, selbst ein
# Bash-Skript; das darf die Bibliothek nicht erneut laden, sonst startet jede Bash die nächste.
# Prozesse begrenzt, damit ein Fehler nur diesen Test trifft.
mkdir -p "${work}/bash-env"
printf 'SHELL := bash\nexport BASH_LIBS := %s/src\nhelp: export BASH_ENV := $${BASH_LIBS}/clitheme.lib.sh\nhelp:\n\t@printThemeValue Wert abc\n' \
    "${ROOT}" > "${work}/bash-env/Makefile"
running="$(ps -u "$(id -u)" -o pid= | wc -l)"
rc=0
out="$( (ulimit -u $(( running + 150 )); env -u CLI_LIBS NO_COLOR=1 timeout 20 make -s -C "${work}/bash-env" help) 2>&1)" || rc=$?
assertEquals "0" "${rc}" "BASH_ENV auf clitheme.lib.sh ohne CLI_LIBS: make help endet mit Exit 0"
assertEquals "       Wert                   abc" "${out}" "BASH_ENV auf clitheme.lib.sh ohne CLI_LIBS: Ausgabe aus cli.lib.sh von CLITheme"

finishTests
