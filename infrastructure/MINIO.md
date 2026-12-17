# Stockage MinIO des médias

Les logos de chaînes de 10 Mo maximum sont téléversés via l’API. Ils sont validés, enregistrés dans le bucket privé `tvchap-media`, puis servis par l’API à une URL publique; les identifiants MinIO ne quittent jamais le backend.

## Développement local

Le développement local n’utilise pas Docker. `start.sh` démarre MinIO comme processus local, conserve ses données dans `.local/minio` et l’arrête avec les autres processus TVChap. Renseignez ces variables dans `backend/.env` :

```dotenv
PUBLIC_API_URL=http://127.0.0.1:8000/api/v1
MINIO_ENDPOINT=http://127.0.0.1:9000
MINIO_ACCESS_KEY=<identifiant MinIO local>
MINIO_SECRET_KEY=<secret MinIO local>
MINIO_BUCKET=tvchap-media
```

Si MinIO répond déjà sur `127.0.0.1:9000`, le script le réutilise. Il peut aussi démarrer un `minio.service` système. Si la commande `minio` n’est pas dans `PATH`, définissez `MINIO_SERVER_BINARY` dans `backend/.env` avec son chemin absolu. Définissez `MINIO_DATA_DIR` pour réutiliser le répertoire de données d’une installation existante; par défaut, le script utilise `.local/minio`.

Si le backoffice ou le mobile accède à l’API via une adresse LAN, définissez `PUBLIC_API_URL` avec cette même adresse afin que les logos soient accessibles depuis ces appareils.

## Production

`docker-compose.prod.yml` démarre MinIO avec un volume persistant. Copiez `.env.production.example` vers `.env.production`, configurez `MINIO_ROOT_USER`, `MINIO_ROOT_PASSWORD` et `PUBLIC_API_URL`, puis lancez Compose avec ce fichier d’environnement. Les logos sont lus par une route publique de l’API; le port et les identifiants MinIO ne sont pas exposés aux clients.

Le champ `channels.logo_url` contient l’URL renvoyée par l’API. Les flux vidéo continuent d’être chiffrés dans `video_sources`.
