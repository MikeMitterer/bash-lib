<!-- Teil der BashLib-Doku; Überblick im README -->
# CLI-Themes und Abstände

**Die Ausgabe im CLI-Theme kommt aus `cli.lib.sh` von
[CLITheme](https://github.com/MikeMitterer/python-clitheme) (ab 0.14.0).**
BashLib bringt keine eigene Fassung mit. Python-Werkzeuge, Makefiles und
Bash-Skripte zeigen damit dasselbe Theme; die Theme-Datei liest nur CLITheme.
Skripte binden wie bisher `tools.lib.sh` ein; wer nur die Ausgabe braucht,
bindet `clitheme.lib.sh` allein ein.

```bash
if [[ "${__TOOLS_LIB__:=}" == "" ]]; then . "${BASH_LIBS}/tools.lib.sh"; fi
printThemeHeading "Werkzeuge"
printThemeRow "--help" "Hilfe anzeigen"
printThemeStatus "✓" "Fertig" OK
```

```bash
CLI_THEME=ocean ./mein-skript.sh --help
```

## Woher die Ausgabe kommt

`clitheme.lib.sh` sucht `cli.lib.sh` in `CLI_LIBS`, sonst im Ordner, den
`clilib-path` nennt, und bindet es ein. `tools.lib.sh`, `apps.lib.sh` und
`make.lib.sh` binden `clitheme.lib.sh` selbst ein.

Die Helfer (`printThemeHeading`, `printThemeRow`, `printThemeValue`,
`printThemeOption`, `printThemeExample`, `printThemeHint`, `printThemeStatus`,
`usageLine`, `themeAccent`, `themeMark` …), die `THEME_*`-Variablen, das
Verhalten ohne Theme-Datei und die Übernahme aus `CLITHEME_EXPORT`
beschreibt CLITheme im README unter
[Use](https://github.com/MikeMitterer/python-clitheme#use). Werte erscheinen
wörtlich, Steuerzeichen darin als `�`.

**Fehlt CLITheme** (kein `CLI_LIBS`, kein `clilib-path`), bricht das Einbinden
ab; eine farblose Ersatzausgabe gibt es nicht. Auf stderr steht:

```text
  ✗ CLITheme fehlt: keine cli.lib.sh unter CLI_LIBS oder clilib-path
       pipx install git+https://github.com/MikeMitterer/python-clitheme.git
```

**Einmal je make-Lauf:** Das Makefile von BashLib holt das Theme einmal als
`CLITHEME_EXPORT` (`clitheme export --bash`); `cli.lib.sh` übernimmt es
geprüft, statt clitheme in jeder Rezeptzeile zu starten.

## Palette

Die feste Palette in `colors.lib.sh` (`RED`, `GREEN`, `NC`, `BOLD`,
`GREP_COLOR_*` …) bleibt in BashLib und folgt keinem Theme.

Bis BashLib 0.5 las `colors.lib.sh` die Datei unter `cli-theme/` selbst und
setzte die Rollen `C_HEAD` … und Abstände `W_KEY` …; `MAKE_THEME` galt als
Ersatzname. Diese Variablen gibt es nicht mehr. Bis BashLib 0.19 brachte
BashLib eine eigene `cli.lib.sh` mit, samt `showMenu`; beide gibt es nicht
mehr.

Zurück zum [README](../README.de.md).
