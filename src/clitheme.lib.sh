#!/usr/bin/env bash
# Nur Bash 3.2 bis zum Einbinden: cli.lib.sh von CLITheme prüft danach selbst auf Bash 5.
[[ -z "${__CLITHEME_LIB__:-}" ]] || return 0
readonly __CLITHEME_LIB__="clitheme.lib.sh"

#------------------------------------------------------------------------------
# Bindet die Ausgabe im CLI-Theme ein: cli.lib.sh aus CLITheme (printTheme…,
# usageLine und die theme…-Bausteine). BashLib bringt keine eigene Fassung mehr mit;
# clitheme ist Voraussetzung. Gesucht wird in CLI_LIBS, sonst über clilib-path.
#
# Fehlt CLITheme, bricht das Einbinden mit einer Meldung samt Installationsbefehl
# auf stderr ab (exit 1, beendet auch das einbindende Skript); eine farblose
# Rückfallebene gibt es nicht.
#
# Für Agenten (bashlib --skill):
#     Zweck:   Ausgabe im CLI-Theme aus cli.lib.sh von CLITheme einbinden (printThemeHeading, printThemeRow, printThemeValue, printThemeHint, printThemeStatus, usageLine); bricht ohne CLITheme mit Installationsbefehl ab
#     Wann:    ein Skript braucht nur die Theme-Ausgabe ohne die übrigen Helfer; tools.lib.sh und apps.lib.sh binden sie selbst ein
#     Wichtig: CLI_LIBS, CLITHEME_INSTALL
#
# Einbinden:
#     if [[ "${__CLITHEME_LIB__:=""}" == "" ]]; then . "${BASH_LIBS}/clitheme.lib.sh"; fi
#------------------------------------------------------------------------------

# Installationsweg von CLITheme für die Meldung, wenn es fehlt
readonly CLITHEME_INSTALL="pipx install git+https://github.com/MikeMitterer/python-clitheme.git"

if [[ -z "${__CLITHEME_CLI_LIB__:-}" ]]; then
    # clilib-path ist ein Bash-Skript: ohne BASH_ENV, denn lädt BASH_ENV eine Datei, die hierher
    # führt (etwa im Makefile), käme jede Bash wieder hierher und startete clilib-path erneut.
    # `|| true`: Fehlt clilib-path, beendete set -e des einbindenden Skripts es sonst schon hier,
    # vor der Meldung.
    CLI_LIBS="${CLI_LIBS:-$(BASH_ENV='' clilib-path 2>/dev/null || true)}"
    if [[ -z "${CLI_LIBS}" || ! -r "${CLI_LIBS}/cli.lib.sh" ]]; then
        printf '  ✗ CLITheme fehlt: keine cli.lib.sh unter CLI_LIBS oder clilib-path\n       %s\n' \
            "${CLITHEME_INSTALL}" >&2
        exit 1
    fi
    # shellcheck source=/dev/null  # liegt in CLITheme, nicht in BashLib
    . "${CLI_LIBS}/cli.lib.sh"
fi
