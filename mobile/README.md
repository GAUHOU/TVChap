# Application mobile TVChap

Application Flutter Android/iOS. Le démarrage présente l'écran Splash puis les deux écrans d'onboarding, avant d'ouvrir l'authentification et le catalogue TVChap.

## Prérequis

- Flutter stable et Dart compatibles avec la contrainte `sdk` de `pubspec.yaml`.
- Backend TVChap démarré sur le port 8000.
- Un émulateur Android ou un simulateur iOS.

## Lancer sur Android

L'URL par défaut vise l'émulateur Android (`10.0.2.2` pointe vers la machine hôte) :

```bash
./start-mobile.sh
```

Depuis VS Code, vous pouvez aussi sélectionner **TVChap Android (émulateur)** dans le menu Exécuter et appuyer sur `F5`. Le rechargement à chaud est activé à l'enregistrement pour ce workspace. Dans le terminal de `flutter run`, la touche `r` recharge le code et `q` quitte l'application.

Pour un appareil physique, configurez l'adresse IP locale de l'ordinateur qui exécute l'API :

```bash
cd mobile
flutter run --dart-define=API_BASE_URL=http://ADRESSE_IP_DU_PC:8000/api/v1
```

Ou avec le lanceur du projet :

```bash
TVCHAP_API_BASE_URL=http://ADRESSE_IP_DU_PC:8000/api/v1 ./start-mobile.sh
```

Le backend doit alors écouter sur une interface accessible depuis le téléphone et autoriser les connexions du réseau local. Pour la production, fournissez l'URL HTTPS de l'API avec `--dart-define=API_BASE_URL=...`.

Le rechargement à chaud est une fonction intégrée à Flutter : il fonctionne en mode debug. Les modifications Dart ordinaires se reflètent sans redémarrer l'application et conservent son état ; une modification Android/iOS native ou certaines modifications structurelles demandent un redémarrage complet.

## Premier périmètre

Les écrans Splash et onboarding utilisent les visuels dans `mobile/assets/splash/` et `mobile/assets/onboarding/`. « Passer » et le dernier « Suivant » ouvrent la connexion. Les écrans d'authentification utilisent les arrière-plans dans `mobile/assets/auth/`.

La connexion et l'inscription utilisent `POST /api/v1/auth/login` et `/signup`. La connexion accepte une adresse e-mail ou un numéro de téléphone. Le catalogue utilise `GET /api/v1/catalog/countries`, `/categories` et `/channels`. L'envoi réel des liens de récupération de mot de passe reste à configurer côté backend. La lecture vidéo, les favoris, les abonnements et les paiements seront ajoutés avec leurs flux backend correspondants.
