# Application mobile TVChap

Application Flutter Android/iOS. Le démarrage présente l'écran Splash puis les deux écrans d'onboarding, avant d'ouvrir l'authentification et le catalogue TVChap.

## Prérequis

- Flutter stable et Dart compatibles avec la contrainte `sdk` de `pubspec.yaml`.
- Backend TVChap démarré sur le port 8000.
- Un émulateur Android ou un simulateur iOS.

## Configuration et lancement Android

L'adresse de l'API est définie une seule fois dans [`mobile/.env`](.env). Modifiez `API_BASE_URL` dans ce fichier pour choisir l'API à utiliser ; VS Code, le script de lancement et les builds lisent tous cette même configuration.

```bash
./start-mobile.sh
```

Depuis VS Code, sélectionnez **TVChap Android** dans le menu Exécuter et appuyez sur `F5`. Le téléphone physique doit pouvoir joindre l'adresse définie dans `mobile/.env`. Dans le terminal de `flutter run`, la touche `r` recharge le code et `q` quitte l'application.

Pour un build, utilisez le même fichier depuis le répertoire `mobile` : `flutter build apk --release --dart-define-from-file=.env` ou `flutter build appbundle --release --dart-define-from-file=.env`.

Le rechargement à chaud est une fonction intégrée à Flutter : il fonctionne en mode debug. Les modifications Dart ordinaires se reflètent sans redémarrer l'application et conservent son état ; une modification Android/iOS native ou certaines modifications structurelles demandent un redémarrage complet.

## Premier périmètre

Les écrans Splash et onboarding utilisent les visuels dans `mobile/assets/splash/` et `mobile/assets/onboarding/`. « Passer » et le dernier « Suivant » ouvrent la connexion. Les écrans d'authentification utilisent les arrière-plans dans `mobile/assets/auth/`.

La connexion et l'inscription utilisent `POST /api/v1/auth/login` et `/signup`. La connexion accepte une adresse e-mail ou un numéro de téléphone. Le catalogue utilise `GET /api/v1/catalog/countries`, `/categories` et `/channels`. L'envoi réel des liens de récupération de mot de passe reste à configurer côté backend. La lecture vidéo, les favoris, les abonnements et les paiements seront ajoutés avec leurs flux backend correspondants.
