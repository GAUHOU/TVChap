# Déploiement de TVChap en production sur un VPS

Ce guide décrit le déploiement manuel de TVChap sur un VPS Ubuntu avec Docker Compose. Le chemin recommandé construit les images directement sur le serveur avec `infrastructure/docker-compose.prod.yml` et `./deploy.sh`. La variante Docker Hub est documentée dans [GUIDE_DOCKER_HUB_ET_DEPLOIEMENT.md](GUIDE_DOCKER_HUB_ET_DEPLOIEMENT.md).

## 1. Architecture de production

```text
Internet
  └── DNS du domaine TVChap
       └── Proxy TLS externe sur 80/443 (Apache ou Nginx de l'hôte)
            └── HTTP 127.0.0.1:8089 → port 8088 du conteneur Nginx
                 └── Nginx conteneurisé
                      ├── /api/* → FastAPI (api:8000)
                      └── /*      → Next.js (backoffice:3000)
```

Compose exécute PostgreSQL 17, Redis 7, MinIO (`ghcr.io/coollabsio/minio:RELEASE.2025-10-15T17-29-55Z`), l'API FastAPI, le backoffice Next.js et Nginx. PostgreSQL, Redis et MinIO restent sur le réseau Docker et leurs ports ne sont pas publiés sur l'hôte. Les données sont stockées dans les volumes nommés `tvchap_postgres_data`, `tvchap_redis_data` et `tvchap_minio_data`.

Le Nginx conteneurisé ne termine pas TLS. Le proxy installé sur le VPS doit recevoir HTTPS, gérer les certificats et relayer vers `http://127.0.0.1:8089`, en conservant `Host`, `X-Forwarded-Proto` et `X-Forwarded-For`. Les WebSockets doivent être relayés pour Next.js. N'exposez pas directement le port 8089 à Internet.

## 2. Préparer le VPS et le dépôt

Prérequis : Ubuntu, Docker Engine, le plugin Docker Compose v2, Git et un proxy TLS installé sur l'hôte. Configurez l'enregistrement DNS `A` de `tvchap.hifadih.net` vers l'adresse publique du VPS et le VirtualHost HTTPS correspondant.

Sur le VPS, clonez le dépôt une première fois :

```bash
git clone https://github.com/GAUHOU/TVChap.git
cd TVChap
```

Pour les mises à jour, récupérez la révision souhaitée dans ce clone avant de lancer le script :

```bash
git fetch origin
git pull --ff-only
```

`deploy.sh` ne fait pas lui-même de `git pull` : il déploie le contenu déjà présent dans le répertoire.

## 3. Configurer les secrets de production

Créez le fichier privé à partir du modèle :

```bash
cp infrastructure/.env.production.example infrastructure/.env.production
chmod 600 infrastructure/.env.production
nano infrastructure/.env.production
```

Renseignez les vraies valeurs, sans conserver les textes d'exemple :

- `DOMAIN_NAME=tvchap.hifadih.net` : domaine public de TVChap.
- `NGINX_BIND_IP=127.0.0.1` et `NGINX_PORT=8089` si le proxy TLS tourne sur le même VPS. Le port du conteneur reste 8088. Si le proxy se trouve ailleurs, choisissez une interface joignable et filtrez strictement le port avec le pare-feu.
- `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD` et `REDIS_PASSWORD`.
- `JWT_SECRET_KEY` : secret aléatoire d'au moins 32 caractères.
- `MINIO_ROOT_USER` et `MINIO_ROOT_PASSWORD` : identifiants propres à cette installation, mot de passe d'au moins 24 caractères.
- `CORS_ORIGINS=https://tvchap.hifadih.net` : origine exacte du backoffice, sans joker `*`.
- `PUBLIC_API_URL=https://tvchap.hifadih.net/api/v1` et `NEXT_PUBLIC_API_URL=/api/v1`.

Ne commitez jamais `infrastructure/.env.production`. Le dépôt l'ignore déjà. Ne réutilisez pas les secrets de développement.

## 4. Déployer depuis les sources sur le VPS

Depuis la racine du dépôt :

```bash
./deploy.sh
```

Le script contrôle Docker, Compose et plusieurs secrets. Il démarre PostgreSQL, Redis et MinIO, attend que PostgreSQL réponde, construit l'image API et exécute `alembic upgrade head` avant de démarrer l'API, le backoffice et Nginx. Une erreur de migration arrête le script. Enfin, il affiche l'état des services Compose.

Les images API et backoffice sont construites sur le VPS. Le premier build peut prendre plus de temps que les suivants. Cette méthode n'est pas un déploiement sans interruption : Compose recrée les services applicatifs.

## 5. Vérifier le déploiement

```bash
docker compose --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.prod.yml ps

docker compose --env-file infrastructure/.env.production \
  -f infrastructure/docker-compose.prod.yml logs --tail=100 api backoffice nginx

curl -fsS http://127.0.0.1:8089/api/v1/health
```

Vérifiez ensuite le domaine en HTTPS depuis un navigateur et depuis un client externe. Confirmez que `/` sert le backoffice et que `/api/v1/health` répond par le domaine public.

## 6. Mise à jour, sauvegarde et retour arrière

Avant une mise à jour, sauvegardez PostgreSQL et les données MinIO. Puis mettez à jour le clone et relancez `./deploy.sh`. Une sauvegarde doit être conservée hors du VPS et une restauration doit être testée sur un environnement isolé ; les volumes Docker ne remplacent pas une sauvegarde.

Les migrations de schéma peuvent rendre un retour à l'ancienne image incompatible. En cas d'échec, consultez les journaux et restaurez la sauvegarde si nécessaire. Ne marquez pas une migration comme appliquée pour contourner une erreur.

Le dépôt fournit un script de sauvegarde de base, mais ne configure pas une planification, une rétention hors serveur ni une restauration automatique vérifiée. Ces tâches doivent être configurées avant l'ouverture en production.

## 7. Variante avec Docker Hub

Utilisez cette variante si vous souhaitez construire les images hors du VPS et publier des versions au registre. Suivez [le guide Docker Hub](GUIDE_DOCKER_HUB_ET_DEPLOIEMENT.md). Elle n'est pas lancée automatiquement par `deploy.sh` ni par GitHub Actions.

## 8. Configurer et compiler l'application mobile pour la production

L'adresse de l'API mobile est définie dans `mobile/.env`. Vérifiez que `API_BASE_URL` contient l'adresse HTTPS publique voulue avant de compiler. Le mobile ne doit pas utiliser `localhost`, l'adresse locale du téléphone ou le port interne du VPS.

Pour générer un APK Android :

```bash
cd mobile
flutter build apk --release \
  --dart-define-from-file=.env
```

Pour générer un bundle Android destiné au Play Store :

```bash
flutter build appbundle --release \
  --dart-define-from-file=.env
```

`mobile/lib/core/api/api_client.dart` lit `API_BASE_URL` comme valeur de compilation. `mobile/.env` est la source unique pour l'application mobile ; modifiez cette valeur une fois avant le lancement ou le build.

## Limites d'automatisation

Le workflow CI vérifie le code et les configurations, mais ne publie pas les images, ne se connecte pas au VPS et ne redémarre pas la production. Le déploiement reste manuel. Cette documentation décrit la configuration du dépôt ; elle ne prouve pas qu'un VPS donné a été configuré ou qu'une version donnée y est active.
