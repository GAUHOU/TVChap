#!/usr/bin/env bash
set -Eeuo pipefail

BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$BASE_DIR/mobile"
ANDROID_SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-${HOME}/Android/Sdk}}"
ADB="$ANDROID_SDK/platform-tools/adb"
EMULATOR="$ANDROID_SDK/emulator/emulator"
AVD_NAME="${TVCHAP_AVD:-Medium_Phone}"
ENV_FILE="$MOBILE_DIR/.env"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

say() { printf '%b%s%b\n' "$1" "$2" "$NC"; }
fail() { say "$RED" "Erreur : $1" >&2; exit 1; }

[[ -d "$MOBILE_DIR" ]] || fail "répertoire mobile introuvable."
command -v flutter >/dev/null 2>&1 || fail "Flutter est introuvable dans PATH."
[[ -x "$ADB" ]] || fail "adb introuvable dans $ANDROID_SDK/platform-tools. Configurez ANDROID_HOME ou ANDROID_SDK_ROOT."
[[ -f "$MOBILE_DIR/pubspec.yaml" ]] || fail "pubspec.yaml introuvable dans mobile/."
[[ -f "$ENV_FILE" ]] || fail "fichier de configuration mobile introuvable : $ENV_FILE"
grep -Eq '^API_BASE_URL=.+$' "$ENV_FILE" || fail "API_BASE_URL est absent ou vide dans mobile/.env."

DEVICE_ID="$("$ADB" devices | awk 'NR > 1 && $2 == "device" { print $1; exit }')"
if [[ -z "$DEVICE_ID" ]]; then
    [[ -x "$EMULATOR" ]] || fail "aucun appareil Android connecté et émulateur introuvable dans $ANDROID_SDK/emulator."
    "$EMULATOR" -list-avds | grep -Fxq "$AVD_NAME" || fail "émulateur '$AVD_NAME' introuvable. Définissez TVCHAP_AVD avec un identifiant de flutter emulators."

    say "$GREEN" "Démarrage de l’émulateur $AVD_NAME..."
    nohup "$EMULATOR" -avd "$AVD_NAME" -no-snapshot -gpu swiftshader_indirect \
        >"/tmp/tvchap-emulator-${UID}.log" 2>&1 </dev/null &

    for _ in $(seq 1 150); do
        DEVICE_ID="$("$ADB" devices | awk 'NR > 1 && $2 == "device" { print $1; exit }')"
        if [[ -n "$DEVICE_ID" ]] && [[ "$("$ADB" -s "$DEVICE_ID" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; then
            break
        fi
        sleep 1
    done
    [[ -n "$DEVICE_ID" ]] || fail "l’émulateur n’a pas démarré. Consultez /tmp/tvchap-emulator-${UID}.log."
fi

say "$GREEN" "Lancement de TVChap sur $DEVICE_ID."
say "$YELLOW" "Enregistrement dans VS Code : rechargement à chaud automatique. Terminal : touche r pour recharger, q pour quitter."
cd "$MOBILE_DIR"
exec flutter run -d "$DEVICE_ID" --dart-define-from-file="$ENV_FILE"
