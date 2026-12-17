#!/usr/bin/env bash
set -Eeuo pipefail

BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$BASE_DIR/backend"
BACKOFFICE_URL="http://localhost:3000"
API_READY_URL="http://127.0.0.1:8000/api/v1/ready"
START_PID_FILE="/tmp/tvchap-start-${UID}.pid"
START_LOG_FILE="/tmp/tvchap-start-${UID}.log"

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

say() { printf '%b%s%b\n' "$1" "$2" "$NC"; }
fail() { say "$RED" "Erreur : $1" >&2; exit 1; }

[[ -x "$BACKEND_DIR/.venv/bin/python" ]] || fail "backend/.venv absent. Créez l'environnement Python et installez backend/requirements.txt."
[[ -f "$BACKEND_DIR/.env" ]] || fail "backend/.env absent. Configurez PostgreSQL avant de créer l'admin."
[[ -d "$BASE_DIR/backoffice/node_modules" ]] || fail "dépendances du backoffice absentes. Lancez npm install dans backoffice/."
command -v curl >/dev/null 2>&1 || fail "curl est requis pour vérifier les services locaux."

if command -v pg_isready >/dev/null 2>&1 && ! pg_isready -h 127.0.0.1 -p 5432 -q; then
    say "$YELLOW" "Démarrage de PostgreSQL..."
    command -v systemctl >/dev/null 2>&1 || fail "PostgreSQL ne répond pas et systemctl est indisponible."
    sudo systemctl start postgresql || fail "impossible de démarrer PostgreSQL."
    pg_isready -h 127.0.0.1 -p 5432 -q || fail "PostgreSQL ne répond toujours pas sur 127.0.0.1:5432."
fi

say "$BLUE" "Création du premier compte superadministrateur TVChap."
say "$YELLOW" "Saisissez l'adresse e-mail et choisissez un mot de passe d'au moins 12 caractères."
(
    cd "$BACKEND_DIR"
    exec ./.venv/bin/python -m app.scripts.create_superadmin
)

if ! curl -fsS "$API_READY_URL" >/dev/null 2>&1 || ! curl -fsS "$BACKOFFICE_URL" >/dev/null 2>&1; then
    if [[ -f "$START_PID_FILE" ]] && kill -0 "$(cat "$START_PID_FILE")" 2>/dev/null; then
        say "$YELLOW" "Le script de démarrage TVChap tourne déjà ; attente de l'API et du backoffice..."
    else
        say "$GREEN" "Démarrage de l'API et du backoffice en arrière-plan..."
        nohup "$BASE_DIR/start.sh" >"$START_LOG_FILE" 2>&1 </dev/null &
        echo "$!" > "$START_PID_FILE"
    fi

    ready=0
    for _ in $(seq 1 60); do
        if curl -fsS "$API_READY_URL" >/dev/null 2>&1 && curl -fsS "$BACKOFFICE_URL" >/dev/null 2>&1; then
            ready=1
            break
        fi
        sleep 1
    done

    if [[ "$ready" -ne 1 ]]; then
        say "$RED" "L'API ou le backoffice n'a pas répondu après 60 secondes."
        say "$YELLOW" "Consultez les journaux : $START_LOG_FILE"
        tail -n 40 "$START_LOG_FILE" 2>/dev/null || true
        exit 1
    fi
fi

say "$GREEN" "Compte créé et services prêts. Ouvrez la page de connexion TVChap : $BACKOFFICE_URL"
say "$YELLOW" "Connectez-vous avec l'adresse et le mot de passe saisis pendant la création."

if command -v xdg-open >/dev/null 2>&1; then
    xdg-open "$BACKOFFICE_URL" >/dev/null 2>&1 &
elif command -v gio >/dev/null 2>&1; then
    gio open "$BACKOFFICE_URL" >/dev/null 2>&1 &
else
    say "$YELLOW" "Ouverture automatique indisponible ; copiez l'adresse ci-dessus dans votre navigateur."
fi
