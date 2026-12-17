# Conception de la base de données TVChap

## Objectif

Ce schéma couvre le catalogue TV multi-pays, les comptes, les droits de diffusion, l'accès gratuit ou payant, les paiements, l'historique utilisateur et l'administration. PostgreSQL conserve les données durables ; Alembic fait évoluer le schéma avec des migrations versionnées.

Les identifiants sont des UUID, les horodatages sont stockés avec fuseau (`timestamptz`) et représentent l'heure UTC. Les prix sont des montants entiers dans la plus petite unité de la devise configurée ; les forfaits actuels sont exprimés en XOF.

## Schéma relationnel

```mermaid
erDiagram
    COUNTRIES ||--o{ CHANNELS : catalogue
    COUNTRIES ||--o{ BROADCAST_RIGHTS : territoire
    COUNTRIES ||--o{ PAYMENT_METHODS : moyens
    CHANNELS }o--o{ CATEGORIES : classement
    CHANNELS ||--o{ VIDEO_SOURCES : sources
    VIDEO_SOURCES ||--o{ VIDEO_QUALITIES : rendus
    CHANNELS ||--o{ BROADCAST_RIGHTS : licences

    USERS ||--o{ AUTH_SESSIONS : sessions
    USERS ||--o{ PASSWORD_RECOVERY_TOKENS : recuperation
    USERS ||--o{ SUBSCRIPTIONS : forfaits
    SUBSCRIPTION_PLANS ||--o{ SUBSCRIPTIONS : choisi
    USERS ||--o{ PAYMENT_TRANSACTIONS : paie
    PAYMENT_METHODS ||--o{ PAYMENT_TRANSACTIONS : traite
    SUBSCRIPTIONS o|--o{ PAYMENT_TRANSACTIONS : reglee_par
    PAYMENT_TRANSACTIONS ||--o{ PAYMENT_WEBHOOK_EVENTS : confirme

    USERS ||--o{ WATCH_SESSIONS : lit
    CHANNELS ||--o{ WATCH_SESSIONS : diffuse
    USERS ||--o{ FAVORITES : prefere
    CHANNELS ||--o{ FAVORITES : favori
    WATCH_SESSIONS ||--o| WATCH_HISTORY : resume
    USERS ||--o{ NOTIFICATIONS : recoit
    USERS ||--o{ DEVICE_REGISTRATIONS : appareils
    USERS ||--o| NOTIFICATION_PREFERENCES : regle
    USERS ||--o{ ADMIN_AUDIT_LOGS : administre

    USERS ||--o{ ROLE_PERMISSIONS : role
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : autorise
    USERS ||--o{ PLATFORM_SETTINGS : modifie
```

## Tables et règles métier

### Catalogue et droits

- `countries` porte le code pays, le drapeau, la devise, le fuseau horaire, les langues et l'état actif.
- `channels` est unique par pays et slug. `is_free` et `is_active` pilotent l'affichage public.
- `categories` et `channel_categories` permettent plusieurs catégories par chaîne.
- `video_sources` sépare les URL d'origine de la fiche publique de chaîne. La colonne `url_ciphertext` contient uniquement une URL chiffrée par le service ; la clé de chiffrement reste hors base, dans la configuration de déploiement. Ne jamais exposer cette colonne à l'API catalogue.
- `video_qualities` décrit les résolutions et débits réellement disponibles pour une source. Une contrainte partielle limite à une source primaire par chaîne.
- `broadcast_rights` conserve le titulaire, le territoire, la référence de contrat et la période autorisée. Une chaîne ne doit être publiée que si ses droits couvrent le territoire et la date courante.
- L'activation d'un pays est contrôlée côté service : exactement cinq chaînes actives et gratuites doivent être configurées.

### Comptes et accès

- `users` contient les informations de profil, le pays préféré, le rôle de base et le hash du mot de passe. Le mot de passe en clair n'est jamais stocké.
- `auth_sessions` ne conserve que le hash des jetons de renouvellement. Le jeton brut est montré au client une seule fois et remplacé lors du renouvellement.
- `password_recovery_tokens` conserve un hash à usage unique avec date d'expiration.
- `permissions` et `role_permissions` préparent les permissions d'administration. Les rôles système de départ (`user`, `admin`, `superadmin`) sont l'enum `user_role`.
- `platform_settings` contient les réglages globaux administrables, dont la durée de découverte. La valeur initiale est 300 secondes.

### Forfaits, paiements et lecture

- `subscription_plans` contient les forfaits configurables. La migration 0002 insère les huit prix indicatifs du cahier des charges.
- `subscriptions` est activé par le backend seulement après confirmation du paiement. Les dates proviennent de l'horloge serveur.
- `payment_methods` décrit un moyen actif par pays et prestataire. Les secrets API des prestataires ne sont pas stockés dans cette table.
- `payment_transactions` conserve le montant, le statut, la référence externe et une clé d'idempotence unique par utilisateur. Le payload conservé est limité aux métadonnées utiles et ne contient pas de code secret Mobile Money.
- `payment_webhook_events` déduplique les notifications externes avec une contrainte unique prestataire/événement ; seul le hash du payload est conservé pour éviter d'archiver des données sensibles inutiles.
- `watch_sessions` est le registre technique des autorisations de lecture. Pour un essai, le serveur fixe `started_at` et `expires_at` ; les appels de contrôle vérifient l'expiration.
- `watch_history` est l'historique effaçable de l'utilisateur et reste distinct du registre technique des sessions.
- `favorites` utilise une clé composée utilisateur/chaîne pour empêcher les doublons.

### Notifications et audit

- `device_registrations` garde les jetons FCM par appareil et plateforme.
- `notifications` garde les messages consultables dans l'application ; `notification_preferences` enregistre les choix de l'utilisateur.
- `admin_audit_logs` enregistre l'acteur, l'action, l'entité et les changements utiles. Ne pas y écrire de mots de passe, jetons, URL de flux déchiffrées ou données de carte.

## Migrations Alembic

| Révision | Contenu |
|---|---|
| `0001_catalog` | Pays, chaînes, catégories et associations chaîne/catégorie |
| `0002_identity_playback` | Utilisateurs, renouvellement de session, offres, abonnements, sessions de lecture et données initiales des forfaits/catégories |
| `0003_platform_features` | Droits, permissions, réglages, sources vidéo, qualités, favoris, historique, moyens/paiements, notifications, audit et préférences utilisateur |

Après création de la base locale `tvchap_db` avec le modèle `template0`, depuis `backend/` et l'environnement Python activé :

```bash
alembic upgrade head
alembic current
```

Pour générer le SQL sans l'appliquer à la base :

```bash
alembic upgrade head --sql
```

La migration `downgrade` supprime les objets introduits par sa révision. Ne pas rétrograder une base contenant des données métier sans sauvegarde et validation préalable.

## État d'application

Les trois révisions et les modèles ORM sont présents dans le dépôt. Les migrations ont été appliquées à `tvchap_db` et la révision active est `0003_platform_features` (`head`). Les tables de paiement, droits, favoris et notifications sont en place ; leurs routes et services restent à développer.
