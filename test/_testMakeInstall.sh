#!/usr/bin/env bash
# ------------------------------------------------------------------------------
# _testMakeInstall.sh — make install installiert die Arbeitskopie mit pipx
#
# Ruft make install mit einem nachgebauten pipx auf (hält nur die Argumente
# fest), dazu mit scheiterndem und fehlendem pipx. Echte pipx-Installationen
# bleiben unberührt.
#
#   ./test/_testMakeInstall.sh
# ------------------------------------------------------------------------------
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# assertEquals, assertContains, … und finishTests aus dieser Arbeitskopie
. "${ROOT}/src/assert.lib.sh"
# Ein umgebendes make (make check) gibt sonst seine Flags weiter
unset MAKEFLAGS MAKELEVEL MFLAGS
# Bash überspringt BASH_ENV, wenn stdin eine Netzverbindung ist und SHLVL unter 2 liegt
# (Erkennung von rshd/sshd). env -i leert SHLVL, und unter einem Agenten ist stdin oft
# ein Socket; dann fänden make info und make hints die Funktionen aus make.lib.sh von CLITheme nicht.
exec < /dev/null

work="$(mktemp -d)"
# shellcheck disable=SC2329  # per trap aufgerufen
cleanup() { command rm -rf -- "${work}"; }
trap cleanup EXIT

# Nachgebautes pipx: schreibt seine Argumente zeilenweise, scheitert mit FAKE_FAIL. Wie das echte
# (1.19) meldet es Fortschritt und Ergebnis auf stderr, mit --quiet nichts; Fehler stehen immer da.
mkdir -p "${work}/bin"
cat > "${work}/bin/pipx" <<'EOF'
#!/usr/bin/env bash
# pipx list --short: die installierten Pakete aus FAKE_LIST
if [[ $1 == list ]]; then printf '%s\n' "${FAKE_LIST:-}"; exit 0; fi
printf '%s\n' "$@" > "${FAKE_LOG}"
[[ -z ${FAKE_FAIL:-} ]] || { echo "pipx kaputt" >&2; exit 1; }
[[ " $* " == *" --quiet "* ]] || { echo "creating virtual environment..."; echo "done! These apps are now available"; } >&2
EOF
chmod +x "${work}/bin/pipx"

# PATH ohne pipx und devtools, wo immer sie installiert sind (isolated-path.sh); make stellt
# .tools/bin dieses Checkouts davor, auch dort dürfen sie nicht liegen.
. "${ROOT}/test/isolated-path.sh"
BASE_PATH="$(isolatedPath "${work}/base-bin" "pipx devtools" bash make git)" || exit 1
requireMissing "${ROOT}/.tools/bin:${BASE_PATH}" pipx devtools

# make install nur im Hauptcheckout; dieser Checkout kann ein Worktree sein. Darum eine Kopie als
# eigenes Repository (Makefile, Werkzeug-Tags, pyproject.toml, src dieses Checkouts), CLITheme in
# ihrem .tools/bin wie nach make setup, und daneben ein verknüpfter Worktree.
realClilib="$(command -v clilib-path)" && realClitheme="$(command -v clitheme)" \
    || { echo "clilib-path oder clitheme fehlt: make setup" >&2; exit 1; }
main="${work}/main"
mkdir -p "${main}/.tools/bin"
cp "${ROOT}/Makefile" "${ROOT}/.dev-tools.conf.sh" "${ROOT}/pyproject.toml" "${main}/"
ln -s "${ROOT}/src" "${main}/src"
ln -s "${realClilib}" "${main}/.tools/bin/clilib-path"
ln -s "${realClitheme}" "${main}/.tools/bin/clitheme"
printf '.tools/\n' > "${main}/.gitignore"
# Eigene Git-Konfiguration der Nutzer (Signieren, Hooks) bleibt draußen
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
git -C "${main}" init -q
git -C "${main}" add -A
git -C "${main}" -c user.name=Test -c user.email=test@example.invalid commit -q -m init
git -C "${main}" worktree add -q "${work}/linked"
main="$(cd "${main}" && pwd -P)"

# Setzt output (ohne Farbcodes) und status. $1 PATH, weitere Argumente: Umgebung für make
# (INSTALL_DIR: anderer Checkout als die Kopie)
runInstall() {
    local path="$1"; shift
    : > "${work}/log"
    output="$(env -i HOME="${work}" PATH="${path}" FAKE_LOG="${work}/log" "$@" \
        make --no-print-directory -C "${INSTALL_DIR:-${main}}" install 2>&1)"
    status=$?
    output="$(printf '%s' "${output}" | sed $'s/\033\\[[0-9;]*m//g; s/\033(B//g')"
}

echo
echo "make install und uninstall"
echo

runInstall "${work}/bin:${BASE_PATH}"
assertEquals "0" "${status}" "pipx vorhanden: Exit 0"
assertEquals $'install\n--force\n--quiet\n--editable\n'"${main}" "$(cat "${work}/log")" "pipx install --force --quiet --editable mit dem Pfad der Arbeitskopie"
assertContains "✓ bashlib bashlib-path aus ${main}" "${output}" "Statuszeile nennt Befehle und Arbeitskopie"
assertNotContains "These apps" "${output}" "keine Meldungen von pipx, auch nicht von stderr"
assertNotContains "creating virtual environment" "${output}" "kein Fortschritt von pipx"

runInstall "${work}/bin:${BASE_PATH}" FAKE_FAIL=1
assertEquals "1" "$(( status != 0 ))" "pipx scheitert: Exit ungleich 0"
assertContains "pipx kaputt" "${output}" "pipx scheitert: Ausgabe von pipx sichtbar"
assertNotContains "✓ bashlib" "${output}" "pipx scheitert: keine Erfolgszeile"

runInstall "${BASE_PATH}"
assertEquals "1" "$(( status != 0 ))" "pipx fehlt: Exit ungleich 0"
assertContains "✗ pipx fehlt" "${output}" "pipx fehlt: Meldung"
assertContains "https://pipx.pypa.io" "${output}" "pipx fehlt: Installationsweg"
assertEquals "" "$(cat "${work}/log")" "pipx fehlt: kein Aufruf"

INSTALL_DIR="${work}/linked" runInstall "${work}/bin:${BASE_PATH}"
assertEquals "1" "$(( status != 0 ))" "im Worktree: Exit ungleich 0"
assertContains "✗ make install nur im Hauptcheckout, nicht in einem Worktree:" "${output}" "im Worktree: Meldung"
assertContains "make -C ${main} install" "${output}" "im Worktree: Befehl für den Hauptcheckout"
assertEquals "" "$(cat "${work}/log")" "im Worktree: kein pipx install"

# Kalter Worktree (ohne .tools/) mit make -j2 und einem devtools, das wie das echte CLITheme nach
# .tools/bin legt: Der Abbruch kommt vor jeder Einrichtung, auch parallel. Kein devtools-Aufruf,
# kein .tools/ und keine .venv im Worktree, kein core.hooksPath im gemeinsamen Repository.
mkdir -p "${work}/fake-devtools"
cat > "${work}/fake-devtools/devtools" <<EOF
#!/usr/bin/env bash
[[ \${1:-} == tstamp ]] && exit 0
printf '%s\\n' "\$*" >> "${work}/devtools.calls"
if [[ \$* == "--project install" ]]; then mkdir -p .tools/bin && ln -sf $(printf '%q' "${realClilib}") .tools/bin/clilib-path; fi
EOF
chmod +x "${work}/fake-devtools/devtools"
: > "${work}/devtools.calls"
INSTALL_DIR="${work}/linked" runInstall "${work}/bin:${work}/fake-devtools:${BASE_PATH}" MAKEFLAGS=-j2
assertEquals "1" "$(( status != 0 ))" "kalter Worktree, make -j2: Exit ungleich 0"
assertContains "✗ make install nur im Hauptcheckout" "${output}" "kalter Worktree, make -j2: Meldung"
assertEquals "" "$(cat "${work}/devtools.calls")" "kalter Worktree, make -j2: kein devtools install"
assertEquals "no no" "$([[ -e ${work}/linked/.tools ]] && printf yes || printf no; printf ' '; [[ -e ${work}/linked/.venv ]] && printf yes || printf no)" \
    "kalter Worktree, make -j2: weder .tools/ noch .venv angelegt"
assertEquals "" "$(git -C "${main}" config core.hooksPath)" "kalter Worktree, make -j2: core.hooksPath unverändert"

# make uninstall: entfernt das Paket aus pyproject.toml dieser Arbeitskopie
: > "${work}/log"
output="$(env -i HOME="${work}" PATH="${work}/bin:${BASE_PATH}" FAKE_LOG="${work}/log" FAKE_LIST="mmit-bashlib 0.15.0" \
    make --no-print-directory -C "${main}" uninstall 2>&1 | sed $'s/\033\\[[0-9;]*m//g; s/\033(B//g')"
assertEquals $'uninstall\n--quiet\nmmit-bashlib' "$(cat "${work}/log")" "make uninstall: pipx uninstall --quiet mmit-bashlib"
assertNotContains "These apps" "${output}" "make uninstall: keine Meldungen von pipx"
assertContains "✓ mmit-bashlib entfernt" "${output}" "make uninstall: Statuszeile"
: > "${work}/log"
output="$(env -i HOME="${work}" PATH="${work}/bin:${BASE_PATH}" FAKE_LOG="${work}/log" FAKE_LIST="mmit-bashlib-andere 1.0" \
    make --no-print-directory -C "${main}" uninstall 2>&1 | sed $'s/\033\\[[0-9;]*m//g; s/\033(B//g')"
assertEquals "" "$(cat "${work}/log")" "make uninstall, nicht installiert: kein pipx uninstall"
assertContains "– mmit-bashlib nicht installiert" "${output}" "make uninstall, nicht installiert: Statuszeile"
rc=0
output="$(env -i HOME="${work}" PATH="${work}/bin:${BASE_PATH}" FAKE_LOG="${work}/log" FAKE_LIST="mmit-bashlib 0.15.0" FAKE_FAIL=1 \
    make --no-print-directory -C "${main}" uninstall 2>&1)" || rc=$?
assertEquals "1" "$(( rc != 0 ))" "make uninstall, pipx scheitert: Exit ungleich 0"
assertContains "pipx kaputt" "${output}" "make uninstall, pipx scheitert: Meldung von pipx trotz --quiet"
assertNotContains "entfernt" "${output}" "make uninstall, pipx scheitert: keine Erfolgszeile"

# Ohne den Starter devtools: require-tools nennt seinen Installationsbefehl, info verweist
# darauf, hints läuft ohne rohe Fehler.
runTarget() {
    output="$(env -i HOME="${work}" PATH="${BASE_PATH}" make --no-print-directory -C "${ROOT}" "$1" 2>&1 < /dev/null)"
    status=$?
    output="$(printf '%s' "${output}" | sed $'s/\033\\[[0-9;]*m//g; s/\033(B//g')"
}
conf() { sed -n "s/^$1=//p" "${ROOT}/.dev-tools.conf.sh"; }
runTarget require-tools
assertEquals "1" "$(( status != 0 ))" "require-tools ohne devtools: Exit ungleich 0"
assertContains "✗ devtools fehlt" "${output}" "require-tools ohne devtools: Meldung"
assertContains "pipx install '$(conf DEVTOOLS_SOURCE)@$(conf DEVTOOLS_TAG)'" "${output}" \
    "require-tools ohne devtools: Installationsbefehl mit Quelle und Tag aus .dev-tools.conf.sh"
assertNotContains "command not found" "${output}" "require-tools ohne devtools: keine rohe Shell-Meldung"

# Mit einem devtools, dessen Prüfung scheitert: require-tools ruft einmal make setup auf und
# prüft danach erneut. Die Einrichtung der .venv muss dafür aktuell sein (make setup), sonst
# installierte setup hier über das Netz.
mkdir -p "${work}/devbin"
cat > "${work}/devbin/devtools" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${FAKE_DEVTOOLS_LOG}"
case "$*" in *" check "*) echo "ProjectTools fehlt (Ersatz)"; exit 1 ;; esac
exit 0
EOF
chmod +x "${work}/devbin/devtools"
assertEquals "0" "$(make --no-print-directory -C "${ROOT}" -q .venv/.installed >/dev/null 2>&1; echo $?)" \
    "Voraussetzung: Einrichtung aktuell (make setup)"
: > "${work}/devtools.log"
output="$(env -i HOME="${work}" PATH="${work}/devbin:${BASE_PATH}" FAKE_DEVTOOLS_LOG="${work}/devtools.log" \
    make --no-print-directory -C "${ROOT}" require-tools 2>&1 < /dev/null)"
status=$?
assertEquals "1" "$(( status != 0 ))" "require-tools, Prüfung scheitert: Exit ungleich 0"
assertEquals $'--project check projecttools\n--project install\n--project check projecttools' \
    "$(grep -v '^tstamp ' "${work}/devtools.log")" "require-tools: prüfen, einmal make setup, erneut prüfen"
assertContains "ProjectTools fehlt (Ersatz)" "${output}" "require-tools: nennt den Grund von devtools"

runTarget info
assertEquals "nicht abrufbar: devtools fehlt (make setup nennt den Installationsbefehl)" \
    "$(sed -n 's/^ *Werkzeugstand  *//p' <<< "${output}")" \
    "info ohne devtools: Zeile Werkzeugstand mit Hinweis statt fehlender Zeilen"
runTarget hints
assertEquals "0" "${status}" "hints ohne devtools: Exit 0"
assertNotContains "nicht abrufbar" "${output}" "hints ohne devtools: keine Zeile ‚nicht abrufbar‘"
# Installationsbefehle nennt hints nicht, auch nicht den des Starters (makefile-conventions)
assertNotContains "$(conf DEVTOOLS_SOURCE)" "${output}" "hints nennt keinen Installationsbefehl des Starters"

help="$(make --no-print-directory -C "${ROOT}" help 2>&1 | sed $'s/\033\\[[0-9;]*m//g; s/\033(B//g')"
assertContains "install" "$(grep -E '^ +install ' <<< "${help}")" "make help nennt install"
# Sichtbare Zeichen, nicht Bytes (Umlaute)
longest="$(python3 -c 'import sys; print(max(len(l) for l in sys.stdin.read().splitlines()))' <<< "${help}")"
assertEquals "1" "$(( longest <= 100 ))" "make help: keine Zeile über 100 Zeichen (längste ${longest})"

finishTests
