#!/usr/bin/env bash
# Preflight fuer SmartysPlayer-IPAs: prueft Build und ALLE angeschlossenen Geraete.
#
# Wichtig: Der GitHub-Build signiert NICHT (kein Zertifikat im CI).
# Eine unsignierte IPA kann NICHT mit ideviceinstaller installiert werden —
# das Signieren uebernimmt iLoader (GUI, pro Geraet eigenes Profil).
# iLoader hat KEINE CLI: 'iloader --help' startet nur die GUI.
set -uo pipefail

DIST="${DIST:-$HOME/Projekte/smartys-ios/dist}"
REPO="$HOME/Projekte/smartys-ios"
BUNDLE_PREFIX="de.smartys.player"

# --- 1. Neueste IPA ------------------------------------------------------
IPA="$(find "$DIST" -maxdepth 1 -type f -iname '*.ipa' -printf '%T@ %p\n' 2>/dev/null \
    | sort -nr | head -n1 | cut -d' ' -f2-)"

echo "======================================"
echo "  Smarty's iOS Preflight"
echo "======================================"

if [[ -z "${IPA:-}" || ! -f "$IPA" ]]; then
    echo "FEHLER: keine IPA in $DIST"
    exit 1
fi

echo
echo "IPA:      $(basename "$IPA")"
echo "Erstellt: $(stat -c '%y' "$IPA" | cut -d. -f1)"
echo "Groesse:  $(du -h "$IPA" | awk '{print $1}')"

# --- 2. Passt die IPA zum letzten Commit? --------------------------------
STALE=0
if git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1; then
    # Nur Code-Aenderungen zaehlen — ein Commit an tools/ sagt nichts ueber den Build
    COMMIT_TS=$(git -C "$REPO" log -1 --format=%ct -- Sources project.yml 2>/dev/null)
    IPA_TS=$(stat -c %Y "$IPA")
    if [[ -n "$COMMIT_TS" ]] && (( IPA_TS < COMMIT_TS )); then
        echo "WARNUNG:  IPA aelter als letzter Code-Commit ($(git -C "$REPO" log -1 --format='%h %s' -- Sources project.yml | cut -c1-48))"
        STALE=1
    else
        echo "Stand:    aktuell zu $(git -C "$REPO" log -1 --format=%h -- Sources project.yml)"
    fi
fi

# --- 3. Signatur ---------------------------------------------------------
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
unzip -q "$IPA" -d "$TMP" 2>/dev/null
APP=$(find "$TMP/Payload" -maxdepth 1 -name '*.app' 2>/dev/null | head -n1)

echo
echo "--- Signatur ---"
SIGNED=0
if [[ -n "$APP" && -d "$APP/_CodeSignature" && -f "$APP/embedded.mobileprovision" ]]; then
    SIGNED=1
    PROV=$(openssl smime -inform der -verify -noverify -in "$APP/embedded.mobileprovision" 2>/dev/null)
    echo "signiert: ja"
    echo "Profil:   $(echo "$PROV" | grep -A1 '<key>Name</key>' | grep -o '<string>[^<]*' | sed 's/<string>//')"
    echo "Ablauf:   $(echo "$PROV" | grep -A1 '<key>ExpirationDate</key>' | grep -o '<date>[^<]*' | sed 's/<date>//')"
else
    echo "signiert: NEIN (kein _CodeSignature / embedded.mobileprovision)"
    echo "-> Installation ausschliesslich ueber iLoader."
fi

# --- 4. Alle Geraete -----------------------------------------------------
echo
echo "--- Geraete ---"

UDIDS=()
while IFS= read -r line; do
    [[ -n "$line" ]] && UDIDS+=("$line")
done < <(idevice_id -l 2>/dev/null)

if (( ${#UDIDS[@]} == 0 )); then
    echo "Kein iPhone/iPad per USB gefunden."
    echo "Hinweis: Kabel pruefen, Geraet entsperren, 'Vertrauen' bestaetigen."
    exit 1
fi

MISSING=0
for UDID in "${UDIDS[@]}"; do
    INFO=$(ideviceinfo -u "$UDID" 2>/dev/null || true)
    if [[ -z "$INFO" ]]; then
        echo
        echo "- $UDID: antwortet nicht (Pairing/Trust pruefen)"
        MISSING=1
        continue
    fi

    NAME=$(echo "$INFO" | awk -F': ' '/^DeviceName/{print $2; exit}')
    MODEL=$(echo "$INFO" | awk -F': ' '/^ProductType/{print $2; exit}')
    IOS=$(echo "$INFO" | awk -F': ' '/^ProductVersion/{print $2; exit}')

    INSTALLED=$(ideviceinstaller -u "$UDID" list 2>/dev/null | grep "$BUNDLE_PREFIX" | head -n1)

    echo
    printf '%s — %s, iOS %s\n' "${NAME:-Unbenannt}" "${MODEL:-?}" "${IOS:-?}"
    echo "  $UDID"
    if [[ -n "$INSTALLED" ]]; then
        VER=$(echo "$INSTALLED" | sed -E 's/^[^,]*, "([^"]*)".*/\1/')
        echo "  installiert: Smartys Player $VER"
    else
        echo "  installiert: NICHT"
        MISSING=1
    fi
done

# --- 5. Fazit ------------------------------------------------------------
echo
echo "======================================"
if (( SIGNED == 0 )); then
    echo " Naechster Schritt: iLoader (GUI, pro Geraet einmal)"
    echo "   $IPA"
    (( MISSING == 1 )) && echo "   -> mindestens ein Geraet hat die App noch nicht"
elif (( STALE == 1 || MISSING == 1 )); then
    echo " Offene Punkte siehe oben."
    exit 2
else
    echo " Alle Geraete aktuell."
fi
echo "======================================"
exit "$MISSING"
