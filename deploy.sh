#!/usr/bin/env bash
# ==============================================================================
# SCRIPT DE DÉPLOIEMENT AUTOMATISÉ EN PRODUCTION (DOCKER COMPOSE)
# Plateforme TVChap
# ==============================================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
INFRA_DIR="$BASE_DIR/infrastructure"
ENV_FILE="$INFRA_DIR/.env.production"
ENV_EXAMPLE="$INFRA_DIR/.env.production.example"
COMPOSE_FILE="$INFRA_DIR/docker-compose.prod.yml"

echo -e "${BLUE}====================================================================${NC}"
echo -e "${BLUE}             DÉPLOIEMENT PRODUCTION - TVCHAP                       ${NC}"
echo -e "${BLUE}====================================================================${NC}"

# 1. Vérification de Docker
if ! command -v docker &> /dev/null; then
    echo -e "${RED}[ERREUR] Docker n'est pas installé sur cette machine.${NC}"
    echo "Installez Docker : curl -fsSL https://get.docker.com | sh"
    exit 1
fi

if docker compose version &> /dev/null; then
    COMPOSE_CMD=(docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE")
elif command -v docker-compose &> /dev/null; then
    COMPOSE_CMD=(docker-compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE")
else
    echo -e "${RED}[ERREUR] Docker Compose n'est pas disponible.${NC}"
    exit 1
fi

# 2. Vérification du fichier d'environnement
if [ ! -f "$ENV_FILE" ]; then
    echo -e "${YELLOW}[ATTENTION] Le fichier $ENV_FILE n'existe pas encore.${NC}"
    if [ -f "$ENV_EXAMPLE" ]; then
        cp "$ENV_EXAMPLE" "$ENV_FILE"
        chmod 600 "$ENV_FILE"
        echo -e "${RED}[ACTION REQUISE] Renseignez vos secrets et votre domaine dans infrastructure/.env.production puis relancez ./deploy.sh${NC}"
        exit 1
    else
        echo -e "${RED}[ERREUR] Fichier modèle $ENV_EXAMPLE introuvable.${NC}"
        exit 1
    fi
fi

read_env_value() {
    local key="$1"
    grep -E "^${key}=" "$ENV_FILE" | head -n 1 | cut -d '=' -f2- | tr -d '"' | tr -d "'" || true
}

require_secret() {
    local key="$1"
    local minimum_length="$2"
    local value
    value=$(read_env_value "$key")
    if [ "${#value}" -lt "$minimum_length" ] || [[ "${value,,}" == *replace* ]] || [[ "${value,,}" == *remplacez* ]] || [[ "${value,,}" == *example* ]]; then
        echo -e "${RED}[ERREUR] La variable $key doit contenir un secret réel (longueur >= $minimum_length).${NC}"
        exit 1
    fi
}

require_secret JWT_SECRET_KEY 32
require_secret POSTGRES_PASSWORD 24
require_secret REDIS_PASSWORD 24
require_secret MINIO_ROOT_PASSWORD 24

CORS_ORIGINS_VAL=$(read_env_value CORS_ORIGINS)
if [ -z "$CORS_ORIGINS_VAL" ] || [ "$CORS_ORIGINS_VAL" = "*" ]; then
    echo -e "${RED}[ERREUR] CORS_ORIGINS doit contenir les origines Web autorisées (sans '*').${NC}"
    exit 1
fi

DOMAIN_NAME=$(read_env_value DOMAIN_NAME)
NGINX_PORT=$(read_env_value NGINX_PORT)
POSTGRES_USER=$(read_env_value POSTGRES_USER)
POSTGRES_DB=$(read_env_value POSTGRES_DB)

DOMAIN_NAME="${DOMAIN_NAME:-tvchap.hifadih.net}"
NGINX_PORT="${NGINX_PORT:-8089}"
POSTGRES_USER="${POSTGRES_USER:-tvchap}"
POSTGRES_DB="${POSTGRES_DB:-tvchap_db}"

echo -e "${GREEN}[OK] Configuration validée ($ENV_FILE).${NC}"
echo -e "${BLUE}Domaine           : ${NC}$DOMAIN_NAME"
echo -e "${BLUE}Port hôte Nginx    : ${NC}$NGINX_PORT (port 8088 dans le conteneur, relayé par le proxy TLS)"

# 3. Démarrage PostgreSQL & Redis et application stricte des migrations
echo -e "${BLUE}[DB] Démarrage de PostgreSQL et Redis...${NC}"
"${COMPOSE_CMD[@]}" up -d postgres redis minio

for attempt in $(seq 1 30); do
    if "${COMPOSE_CMD[@]}" exec -T postgres pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" >/dev/null 2>&1; then
        break
    fi
    if [ "$attempt" -eq 30 ]; then
        echo -e "${RED}[ERREUR] PostgreSQL n'est pas prêt après 60 secondes.${NC}"
        exit 1
    fi
    sleep 2
done

echo -e "${BLUE}[DB] Build de l'API et exécution des migrations Alembic...${NC}"
"${COMPOSE_CMD[@]}" build api
"${COMPOSE_CMD[@]}" run --rm --no-deps api sh -c "python -m app.scripts.wait_for_database && alembic upgrade head"

# 4. Build et démarrage de toute la pile applicative
echo -e "${BLUE}[APP] Démarrage de l'API, du Backoffice et de Nginx...${NC}"
"${COMPOSE_CMD[@]}" up -d --build --force-recreate --remove-orphans

echo -e "${GREEN}[PROXY] Nginx expose HTTP sur le port $NGINX_PORT.${NC}"
echo -e "${GREEN}[PROXY] Vérifiez que votre proxy externe termine TLS (443) et relaie vers 127.0.0.1:$NGINX_PORT.${NC}"

echo -e "${GREEN}====================================================================${NC}"
echo -e "${GREEN}   DÉPLOIEMENT TVCHAP TERMINÉ AVEC SUCCÈS !                         ${NC}"
echo -e "${GREEN}====================================================================${NC}"
"${COMPOSE_CMD[@]}" ps
