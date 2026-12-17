# Déploiement de TVChap en production sur VPS

Ce guide correspond aux fichiers `infrastructure/docker-compose.prod.yml`, `infrastructure/nginx/conf.d/app.conf` et `deploy.sh`.
Nginx conteneurisé écoute en HTTP sur le port `8088`; la terminaison TLS (HTTPS sur 80/443) est assurée par le proxy externe installé sur le VPS (Apache ou Nginx hôte).

## 1. Préparer le serveur

Prévoir un VPS Ubuntu avec **Docker Engine** et **Docker Compose v2**.
- Les ports publics `80` et `443` sont gérés par le proxy TLS externe.
- Le port `8088` doit être accessible uniquement depuis `127.0.0.1` (protégé d'Internet par le pare-feu).
- Configurez le DNS `A` de votre domaine (ex. `tvchap.example`) vers l'IP publique du VPS, puis configurez un VirtualHost HTTPS pointant vers `http://127.0.0.1:8088` en conservant `Host`, `X-Forwarded-Proto` et `X-Forwarded-For`.

## 2. Configurer les secrets

```bash
cp infrastructure/.env.production.example infrastructure/.env.production
chmod 600 infrastructure/.env.production
nano infrastructure/.env.production
```

Renseignez impérativement :
- `JWT_SECRET_KEY` (au moins 32 caractères aléatoires)
- `POSTGRES_PASSWORD`, `REDIS_PASSWORD`, `MINIO_ROOT_PASSWORD` (au moins 24 caractères chacun)
- `CORS_ORIGINS` (origine exacte du domaine sans `*`)
- `PUBLIC_API_URL` (ex. `https://tvchap.example/api/v1`) et `NEXT_PUBLIC_API_URL=/api/v1`

Ne commitez jamais `infrastructure/.env.production`.

## 3. Déployer et appliquer les migrations

```bash
./deploy.sh
```

Le script :
1. Contrôle la présence de Docker, Docker Compose et des secrets requis.
2. Démarre `postgres`, `redis` et `minio`, puis attend que PostgreSQL soit prêt (`pg_isready`).
3. Construit l'image `api` et applique les migrations Alembic (`alembic upgrade head`) **avant** de démarrer le reste de la pile.
4. Démarre `api`, `backoffice` (Next.js Standalone) et `nginx`.

## 4. Vérifications après déploiement

```bash
docker compose --env-file infrastructure/.env.production -f infrastructure/docker-compose.prod.yml ps
docker compose --env-file infrastructure/.env.production -f infrastructure/docker-compose.prod.yml logs --tail=100 api backoffice nginx
```

- L'API répond sur `/api/v1/health`.
- Le back-office est servi sur `/`.
- PostgreSQL, Redis et MinIO ne publient aucun port sur Internet.
