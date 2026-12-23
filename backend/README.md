# Backend TVChap

API initiale en FastAPI, avec PostgreSQL asynchrone et migrations Alembic.

## Périmètre déjà posé

- Vérification de vie de l'API et de disponibilité de PostgreSQL.
- Inscription, connexion, jeton d'accès JWT, rotation/révocation du jeton de renouvellement.
- Modèles de pays, chaînes et catégories avec association plusieurs-à-plusieurs.
- Endpoints publics en lecture seule pour les pays, catégories et chaînes actives.
- Filtres par pays, catégorie, statut gratuit et nom de chaîne.
- Administration initiale du catalogue et règle d'au moins deux chaînes gratuites actives avant activation d'un pays.
- Forfaits tarifaires initiaux du cahier et sessions de lecture/essai contrôlées par le serveur.
- Profil utilisateur, favoris persistants et historique effaçable alimenté par les sessions serveur terminées.
- Migrations PostgreSQL Alembic.

La conception des entités, des contraintes et des trois révisions est décrite dans [CONCEPTION_BASE_DONNEES.md](../docs/CONCEPTION_BASE_DONNEES.md).

Les URL de diffusion et les paiements ne sont pas encore intégrés : le prestataire de paiement et les sources vidéo autorisées restent à choisir. Les sessions de lecture vérifient l'accès et enregistrent la fenêtre d'essai, mais ne délivrent pas encore de jeton CDN. L'API publique ne renvoie aucune URL de flux.

## Développement local sans Docker

En développement, l'API s'exécute directement sur la machine et se connecte au PostgreSQL local. Docker est réservé au déploiement en production.

Le rôle `tvchap` a été créé. La création de la base a échoué parce que PostgreSQL refuse de cloner le modèle `template1` dont la collation a changé. Créez la base à partir de `template0`, qui est le modèle PostgreSQL prévu pour une base vierge :

```bash
sudo -u postgres createdb --owner=tvchap --template=template0 tvchap_db
```

Cela évite de modifier les bases système `postgres` et `template1`. La [documentation PostgreSQL sur CREATE DATABASE](https://www.postgresql.org/docs/current/sql-createdatabase.html) décrit `template0` comme le modèle propre destiné aux bases vierges.

La configuration locale avec le rôle, le mot de passe et la base demandés est dans `backend/.env`, fichier ignoré par Git. Pour lancer l'API :

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
alembic upgrade head
uvicorn app.main:app --reload
```

Les migrations sont appliquées à la base locale jusqu'à `0004_user_profile_preferences`. La commande `alembic upgrade head` peut être relancée sans réappliquer les révisions déjà enregistrées.

- Documentation OpenAPI : `http://localhost:8000/docs`
- Contrôle API : `GET /api/v1/health`
- Contrôle base : `GET /api/v1/ready`
- Catalogue : `GET /api/v1/catalog/countries`, `/categories` et `/channels`
- Inscription et connexion : `POST /api/v1/auth/signup` et `/login`
- Liste des forfaits : `GET /api/v1/subscriptions/plans`
- Préparation, démarrage, battement de contrôle et fin de lecture : `/api/v1/playback/sessions`
- Administration des plans, des rôles et du catalogue : `/api/v1/admin/...`

Créer le premier compte superadmin dans un second terminal, depuis `backend` avec l'environnement virtuel activé :

```bash
python -m app.scripts.create_superadmin
```

Ce script ne crée le compte que si aucun superadmin actif n'existe.

## Déploiement Docker en production

Sur le serveur, installer Docker avec le plugin Docker Compose, puis créer `infrastructure/.env.production` à partir de `.env.production.example`. Remplacer les secrets d'exemple par des secrets uniques ; utiliser des caractères URL sûrs pour `POSTGRES_PASSWORD` et `REDIS_PASSWORD` car Compose construit les URL de connexion.

```bash
docker compose --env-file infrastructure/.env.production -f infrastructure/docker-compose.prod.yml up --build -d
```

En production, PostgreSQL et Redis tournent aussi dans Docker avec des volumes persistants. L'API est exposée uniquement sur le réseau interne Compose ; la terminaison HTTPS et le reverse proxy doivent être configurés devant elle.

## Filtre du catalogue

Exemple : `GET /api/v1/catalog/channels?country=CI&free_only=true&limit=20`.

Les routes d'administration sont sous `/api/v1/admin/catalog`. Les rôles admin doivent être attribués par un superadmin depuis les opérations sécurisées prévues à cet effet ; la gestion complète des administrateurs est encore à construire.
