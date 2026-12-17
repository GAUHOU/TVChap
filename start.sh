#!/usr/bin/env bash
set -Eeuo pipefail

BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$BASE_DIR/backend"
BACKOFFICE_DIR="$BASE_DIR/backoffice"
API_URL="http://127.0.0.1:8000"
BACKOFFICE_URL="http://localhost:3000"
MINIO_HEALTH_URL="http://127.0.0.1:9000/minio/health/live"

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

BACKEND_PID=""
BACKOFFICE_PID=""
MINIO_PID=""

say() { printf '%b%s%b\n' "$1" "$2" "$NC"; }
fail() { say "$RED" "Erreur : $1" >&2; exit 1; }

cleanup() {
    trap - INT TERM EXIT
    say "$BLUE" "Arrêt des services démarrés par start.sh..."
    for pid in "$BACKOFFICE_PID" "$BACKEND_PID" "$MINIO_PID"; do
        if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
        fi
    done
    for pid in "$BACKOFFICE_PID" "$BACKEND_PID" "$MINIO_PID"; do
        if [[ -n "$pid" ]]; then wait "$pid" 2>/dev/null || true; fi
    done
    say "$GREEN" "TVChap est arrêté."
}
trap cleanup INT TERM EXIT

printf '%b\n' "${BLUE}==========================================================${NC}"
printf '%b\n' "${BLUE}             Démarrage de TVChap (local)                 ${NC}"
printf '%b\n' "${BLUE}==========================================================${NC}"

[[ -d "$BACKEND_DIR" ]] || fail "répertoire backend introuvable : $BACKEND_DIR"
[[ -d "$BACKOFFICE_DIR" ]] || fail "répertoire backoffice introuvable : $BACKOFFICE_DIR"
[[ -x "$BACKEND_DIR/.venv/bin/uvicorn" ]] || fail "environnement Python absent. Créez backend/.venv puis installez backend/requirements.txt."
[[ -f "$BACKEND_DIR/.env" ]] || fail "backend/.env absent. Configurez la connexion PostgreSQL locale avant le démarrage."
[[ -d "$BACKOFFICE_DIR/node_modules" ]] || fail "dépendances Next.js absentes. Lancez npm install dans backoffice/ avant le démarrage."
command -v npm >/dev/null 2>&1 || fail "npm est introuvable. Installez Node.js et npm."
command -v curl >/dev/null 2>&1 || fail "curl est introuvable. Installez curl pour vérifier les services locaux."

if curl -fsS "$MINIO_HEALTH_URL" >/dev/null 2>&1; then
    say "$YELLOW" "MinIO déjà actif sur 127.0.0.1:9000 (réutilisé)."
else
    MINIO_BINARY="${MINIO_SERVER_BINARY:-}"
    if [[ -z "$MINIO_BINARY" ]]; then MINIO_BINARY="$(command -v minio || true)"; fi
    if [[ -z "$MINIO_BINARY" ]]; then
        MINIO_BINARY="$("$BACKEND_DIR/.venv/bin/python" - "$BACKEND_DIR/.env" <<'PY'
import sys
from dotenv import dotenv_values
print(dotenv_values(sys.argv[1]).get("MINIO_SERVER_BINARY") or "")
PY
)"
    fi
    if [[ -n "$MINIO_BINARY" && ! -x "$MINIO_BINARY" ]]; then
        MINIO_BINARY="$(command -v "$MINIO_BINARY" || true)"
    fi

    if [[ -z "$MINIO_BINARY" ]] && command -v systemctl >/dev/null 2>&1 && systemctl cat minio.service >/dev/null 2>&1; then
        say "$GREEN" "Démarrage du service système MinIO..."
        sudo systemctl start minio.service || fail "impossible de démarrer minio.service. Vérifiez le service et vos droits sudo."
        for attempt in {1..30}; do
            if curl -fsS "$MINIO_HEALTH_URL" >/dev/null 2>&1; then break; fi
            sleep 1
        done
        curl -fsS "$MINIO_HEALTH_URL" >/dev/null 2>&1 || fail "minio.service ne répond pas sur 127.0.0.1:9000."
        say "$GREEN" "MinIO est prêt sur 127.0.0.1:9000."
    else
        [[ -n "$MINIO_BINARY" && -x "$MINIO_BINARY" ]] || fail "MinIO ne répond pas et son exécutable est introuvable. Installez MinIO ou définissez MINIO_SERVER_BINARY dans backend/.env."

        say "$GREEN" "Démarrage de MinIO avec le stockage local persistant..."
        mkdir -p "$BASE_DIR/.local"
        (
            exec "$BACKEND_DIR/.venv/bin/python" "$BACKEND_DIR/app/scripts/run_local_minio.py" \
                "$BACKEND_DIR/.env" "$MINIO_BINARY" "$BASE_DIR/.local/minio"
        ) >"$BASE_DIR/.local/minio.log" 2>&1 &
        MINIO_PID=$!

        for attempt in {1..30}; do
            if curl -fsS "$MINIO_HEALTH_URL" >/dev/null 2>&1; then break; fi
            if ! kill -0 "$MINIO_PID" 2>/dev/null; then
                tail -n 20 "$BASE_DIR/.local/minio.log" >&2 || true
                fail "MinIO s'est arrêté pendant son démarrage. Vérifiez backend/.env et le journal .local/minio.log."
            fi
            sleep 1
        done
        curl -fsS "$MINIO_HEALTH_URL" >/dev/null 2>&1 || {
            tail -n 20 "$BASE_DIR/.local/minio.log" >&2 || true
            fail "MinIO ne répond pas après 30 secondes. Vérifiez le journal .local/minio.log."
        }
        say "$GREEN" "MinIO est prêt sur 127.0.0.1:9000."
    fi
fi

if command -v pg_isready >/dev/null 2>&1 && ! pg_isready -h 127.0.0.1 -p 5432 -q; then
    say "$YELLOW" "PostgreSQL ne répond pas sur 127.0.0.1:5432. Tentative de démarrage du service..."
    if command -v systemctl >/dev/null 2>&1; then
        sudo systemctl start postgresql || fail "impossible de démarrer PostgreSQL. Vérifiez le service et vos droits sudo."
    else
        fail "PostgreSQL est indisponible. Démarrez-le puis relancez start.sh."
    fi
    pg_isready -h 127.0.0.1 -p 5432 -q || fail "PostgreSQL ne répond toujours pas sur 127.0.0.1:5432."
fi

if curl -fsS "$API_URL/api/v1/health" >/dev/null 2>&1; then
    say "$YELLOW" "API déjà active sur $API_URL (réutilisée)."
else
    say "$GREEN" "Démarrage de l'API FastAPI sur le port 8000..."
    (
        cd "$BACKEND_DIR"
        # The Android app on a physical device reaches this API through the
        # computer's LAN address; loopback-only binding would reject it.
        exec ./.venv/bin/uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
    ) &
    BACKEND_PID=$!
fi

if curl -fsS "$BACKOFFICE_URL" >/dev/null 2>&1; then
    say "$YELLOW" "Backoffice déjà actif sur $BACKOFFICE_URL (réutilisé)."
else
    say "$GREEN" "Démarrage du backoffice Next.js sur le port 3000..."
    (
        cd "$BACKOFFICE_DIR"
        export NEXT_PUBLIC_API_URL="$API_URL/api/v1"
        exec npm run dev -- --hostname 127.0.0.1 --port 3000
    ) &
    BACKOFFICE_PID=$!
fi

say "$GREEN" "API :        $API_URL"
say "$GREEN" "Swagger :    $API_URL/docs"
say "$GREEN" "Backoffice : $BACKOFFICE_URL"
say "$YELLOW" "Appuyez sur Ctrl+C pour arrêter les services lancés par ce script."

while true; do
    if [[ -n "$BACKEND_PID" ]] && ! kill -0 "$BACKEND_PID" 2>/dev/null; then
        say "$RED" "Le processus API s'est arrêté. Consultez le message d'erreur ci-dessus."
        exit 1
    fi
    if [[ -n "$BACKOFFICE_PID" ]] && ! kill -0 "$BACKOFFICE_PID" 2>/dev/null; then
        say "$RED" "Le processus du backoffice s'est arrêté. Consultez le message d'erreur ci-dessus."
        exit 1
    fi
    sleep 1
done
