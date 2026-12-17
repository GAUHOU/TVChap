# Back-office TVChap

Interface Web Next.js pour l’administration de TVChap. Cette première version comprend la connexion des comptes administrateur, un tableau de bord de synthèse et la consultation/recherche des chaînes existantes.

## Développement local

Le back-office se lance directement sur la machine. L’API FastAPI doit être démarrée dans `backend` et PostgreSQL local doit être disponible.

```bash
cd backoffice
npm install
cp .env.example .env.local
npm run dev
```

Ouvrir [http://localhost:3000](http://localhost:3000). L’URL API peut être modifiée avec `NEXT_PUBLIC_API_URL`. L’origine `http://localhost:3000` doit figurer dans `CORS_ORIGINS` côté backend.

Pour créer le premier compte administrateur, lancer depuis `backend` :

```bash
source .venv/bin/activate
python -m app.scripts.create_superadmin
```

Les formulaires d’ajout/modification et les autres rubriques du cahier des charges seront raccordés à mesure que leurs routes API seront disponibles.
