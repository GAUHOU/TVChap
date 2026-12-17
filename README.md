# TVChap

TVChap comprend une API FastAPI, un backoffice Next.js et une application mobile Flutter. En production, l'API et le backoffice sont servis derrière Nginx, avec PostgreSQL, Redis et MinIO sur le réseau Docker.

## Développement local

Configurez `backend/.env` puis démarrez les services de développement avec :

```bash
./start.sh
```

Le script utilise le PostgreSQL installé localement et démarre MinIO lorsqu'il n'est pas déjà disponible. Voir [backend/README.md](backend/README.md) et [mobile/README.md](mobile/README.md) pour les composants.

## Production sur VPS

La voie recommandée construit les images sur le VPS :

1. Installez Docker Engine et Docker Compose v2 sur Ubuntu.
2. Faites pointer le DNS `A` de `tvchap.hifadih.net` vers le VPS, puis clonez ce dépôt sur le serveur.
3. Copiez `infrastructure/.env.production.example` vers `infrastructure/.env.production`, puis configurez les secrets et le domaine.
4. Configurez le DNS et un proxy TLS externe sur 80/443, qui relaie vers `127.0.0.1:8088`.
5. Depuis la racine du dépôt, lancez `./deploy.sh`.

Le script démarre les services de données, attend PostgreSQL, applique les migrations Alembic, puis construit et démarre l'API, le backoffice et Nginx. Les procédures détaillées et la variante Docker Hub sont ici :

- [Déploiement VPS depuis les sources](docs/DEPLOIEMENT_PRODUCTION_VPS.md)
- [Publication et déploiement avec Docker Hub](docs/GUIDE_DOCKER_HUB_ET_DEPLOIEMENT.md)

Ne versionnez jamais `infrastructure/.env.production`. Le workflow GitHub Actions vérifie le code mais ne publie pas les images et ne déploie pas sur le VPS.
