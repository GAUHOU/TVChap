# Publication des images TVChap et déploiement par Docker Hub

Cette procédure construit les images sur une machine de préparation, les publie dans un registre compatible Docker Hub, puis les récupère sur le VPS. Elle utilise `infrastructure/docker-compose.hub.yml`. Le déploiement sur le serveur reste manuel ; GitHub Actions ne publie pas ces images.

## 1. Variables de registre

Dans `infrastructure/.env.production` sur le VPS, définissez :

```dotenv
DOCKER_IMAGE_PREFIX=votre-identifiant-dockerhub
IMAGE_TAG=2026-12-17-a1b2c3d
```

Exemple de tag : `2026-12-17-a1b2c3d`. En production, préférez un tag unique à `latest` afin de rendre les déploiements et retours arrière traçables. Pour un registre privé, connectez Docker au registre sur la machine de build et sur le VPS.

## 2. Construire les images

Depuis la racine du dépôt, remplacez les variables par les valeurs réelles :

```bash
REGISTRY_USER=votre-identifiant-dockerhub
IMAGE_TAG=2026-12-17-a1b2c3d

docker login

docker build \
  -t "$REGISTRY_USER/tvchap-api:$IMAGE_TAG" \
  ./backend

docker build \
  --build-arg NEXT_PUBLIC_API_URL=/api/v1 \
  -t "$REGISTRY_USER/tvchap-backoffice:$IMAGE_TAG" \
  ./backoffice
```

La configuration Next.js est incluse à la compilation de l'image. `NEXT_PUBLIC_API_URL` doit donc rester un chemin relatif (`/api/v1`) afin que l'interface passe par le Nginx du même domaine.

## 3. Publier

```bash
docker push "$REGISTRY_USER/tvchap-api:$IMAGE_TAG"
docker push "$REGISTRY_USER/tvchap-backoffice:$IMAGE_TAG"
```

Ne publiez pas `.env.production` ni aucun secret dans les images.

## 4. Déployer sur le VPS

Copiez la révision du dépôt contenant `infrastructure/docker-compose.hub.yml` et `infrastructure/nginx/` sur le serveur. Conservez le fichier privé `infrastructure/.env.production`, puis définissez-y `DOCKER_IMAGE_PREFIX` et `IMAGE_TAG` pour la version publiée.

Depuis la racine du dépôt sur le VPS :

```bash
docker login

docker compose \
  --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.hub.yml pull

docker compose \
  --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.hub.yml up -d postgres redis minio

until docker compose \
  --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.hub.yml exec -T postgres \
  sh -c 'pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB"'; do
  sleep 2
done

docker compose \
  --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.hub.yml run --rm --no-deps api \
  sh -c 'python -m app.scripts.wait_for_database && alembic upgrade head'

docker compose \
  --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.hub.yml up -d --remove-orphans

docker compose \
  --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.hub.yml ps
```

Si une migration échoue, n'exposez pas la nouvelle version. Diagnostiquez l'erreur et restaurez la sauvegarde si nécessaire. Les migrations ne doivent pas être contournées par un marquage artificiel.

## 5. Vérifier et revenir à une version précédente

Consultez l'état et les journaux :

```bash
docker compose --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.hub.yml ps
docker compose --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.hub.yml logs --tail=100 api backoffice nginx
curl -fsS http://127.0.0.1:8088/api/v1/health
```

Pour revenir à une version antérieure, pointez `IMAGE_TAG` sur le tag précédent et relancez `pull`, puis `up -d`. Cette opération ne restaure pas les données de base : une migration de schéma peut empêcher un retour applicatif simple. Sauvegardez et planifiez le retour de schéma séparément.

## Automatisation CI

Le workflow GitHub Actions actuel vérifie le code et la configuration Compose. Il ne fait ni `docker login`, ni `docker build`/`push`, ni connexion au VPS. Il faut donc publier les images et lancer la procédure de déploiement explicitement.
