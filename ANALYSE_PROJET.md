# Analyse du projet TVChap

**Objet :** évaluer le cahier des charges d'une plateforme de télévision en direct et préciser les décisions à prendre avant le développement.  
**Périmètre de l'analyse :** cahier des charges fourni et contenu visible du dossier de travail au 14 décembre 2026.

## Synthèse

Le projet répond à un besoin identifiable : donner accès à des chaînes en direct avec une offre gratuite, des abonnements peu coûteux et une qualité vidéo adaptée aux réseaux mobiles. Le cahier des charges couvre les fonctions principales d'une plateforme complète, mais il ne constitue pas encore un plan directement exécutable. Plusieurs règles commerciales et techniques restent à arbitrer, en particulier les droits de diffusion, la gratuité de cinq minutes, le coût de la vidéo et les paiements.

Le dossier de travail examiné ne contient pas de code, de configuration, de documentation technique ou de tests visibles. L'état observable est donc celui d'un projet à cadrer et à démarrer ; il n'est pas possible d'évaluer une implémentation existante ni de confirmer qu'une fonctionnalité est déjà réalisée.

**Conclusion :** la première étape devrait être une validation de faisabilité centrée sur la Côte d'Ivoire, avant de développer simultanément les applications mobiles, l'API, le back-office et une distribution vidéo à grande échelle.

## 1. État du dossier

À la date de l'analyse, la racine contient uniquement les répertoires spéciaux `.agents`, `.aws`, `.codex` et `.git`. Aucun fichier source, manifeste de dépendances, README, schéma de base de données, script de déploiement ou suite de tests n'est visible. Le cahier des charges fourni est la seule description fonctionnelle disponible.

Cela ne permet pas de conclure qu'aucun travail n'existe ailleurs ; cela signifie que le dossier transmis ne permet pas de le vérifier. Il faudra récupérer le dépôt ou les documents techniques existants avant une revue de code ou un audit d'avancement.

## 2. Lecture du besoin

La solution envisagée comporte quatre produits étroitement liés :

1. **Application mobile Flutter** pour Android et iOS : catalogue, lecture, recherche, favoris, historique, profil, abonnements, paiement et réglages de consommation.
2. **API et services backend** : comptes, catalogues par pays, catégories, droits d'accès, abonnements, paiements, sessions de lecture, notifications et administration.
3. **Back-office Web Next.js** : gestion des pays, chaînes, flux, offres, utilisateurs, paiements, administrateurs et statistiques.
4. **Chaîne de diffusion vidéo** : sources autorisées, préparation des flux, variantes de qualité, hébergement/origine et distribution via CDN.

Le modèle commercial prévoit cinq chaînes gratuites par pays, les autres chaînes accessibles sur abonnement, et des forfaits allant de 50 FCFA pour deux heures à 12 000 FCFA pour un an. Le lancement doit se faire en Côte d'Ivoire, puis s'étendre à d'autres pays. La vidéo adaptative, l'économie de données et l'administration centralisée sont des exigences structurantes, pas de simples options d'interface.

## 3. Évaluation et points solides

- Le périmètre de lancement est identifié : la Côte d'Ivoire, avec une extension ultérieure.
- Les besoins utilisateurs sont détaillés : pays, catégories, recherche, lecture, favoris, historique, profil et notifications.
- Les principaux domaines métier sont identifiés : catalogue, accès, abonnements, paiement, administration et sécurité.
- Les technologies proposées forment un ensemble cohérent pour une première architecture : Flutter, Next.js, FastAPI, PostgreSQL, Redis, HLS, FFmpeg et CDN. Elles restent des propositions à valider, et non des choix déjà implémentés.
- Le cahier souligne correctement que les droits de diffusion, la sécurité côté serveur et les coûts de bande passante conditionnent la réussite du service.

## 4. Décisions à prendre avant le développement

### 4.1 Droits et disponibilité des chaînes

Établir, chaîne par chaîne, la source du signal, le titulaire des droits, les territoires autorisés, les supports de diffusion, les restrictions éventuelles et la durée des autorisations. Les chaînes citées comme exemples ne doivent pas être considérées comme disponibles tant que ces éléments ne sont pas confirmés. Le changement de pays dans l'application devra respecter les droits territoriaux réellement obtenus.

**Décision préalable :** ne retenir dans le pilote que des flux dont la provenance et l'autorisation sont documentées.

### 4.2 Règle des cinq minutes

Le cahier indique qu'une nouvelle session sur une chaîne payante redonne cinq minutes. Cette règle peut être répétée en quittant puis en rouvrant le lecteur ; elle ne limite donc pas clairement la découverte et peut être utilisée pour éviter l'abonnement. Elle est en tension avec l'exigence de prévention des contournements.

Préciser si la période est accordée une fois par chaîne et par compte, une fois par période, ou à chaque session. Définir aussi le traitement des utilisateurs non connectés, des coupures réseau, des changements d'appareil et de la fermeture de l'application. Le serveur doit décider de l'éligibilité et de l'heure d'expiration ; le lecteur ne doit pas faire autorité. Un démarrage après lecture effective peut être traduit en session serveur et en signal de lecture périodique, avec une marge claire pour les pertes de réseau.

### 4.3 Abonnements et paiements

Préciser ce qu'un forfait débloque : tout le catalogue payant ou seulement certaines chaînes, tous les pays ou un catalogue donné, un ou plusieurs appareils, et combien de lectures simultanées. Définir les règles de renouvellement, d'expiration, de remboursement, de changement de formule et de reprise après paiement en attente.

Choisir les prestataires et les moyens de paiement réellement accessibles sur le marché de lancement. Le backend devra activer un forfait à partir d'une confirmation vérifiée du prestataire, traiter les notifications de façon idempotente et conserver l'historique des états de transaction. Les petits forfaits doivent faire l'objet d'une étude de rentabilité tenant compte des frais fixes et variables de paiement, de la bande passante, du CDN, des droits et du support.

### 4.4 Diffusion vidéo et qualité

Le tableau des débits est indicatif et ne garantit pas la qualité réellement disponible. Les chaînes devront fournir ou autoriser une source compatible avec la préparation et la distribution des variantes HLS. Le choix entre flux déjà encodés, transcodage et fournisseur de diffusion doit être établi à partir des sources, du nombre de chaînes, des utilisateurs simultanés et des coûts.

Il faut transformer les intentions de performance en seuils mesurables : temps maximal avant lecture, taux d'échec de démarrage, comportement de reprise, qualité minimale, disponibilité attendue, capacité simultanée et limites de consommation. Les réseaux faibles doivent être testés sur des appareils et connexions réels ; la compatibilité avec la 2G ne peut pas être présumée pour un direct HLS.

Le suivi de consommation doit préciser ce qui est mesuré et comment. La valeur illustrative de 85 Mo sur 45 minutes correspond à environ 1,9 Mo/minute, mais devra être validée sur les flux effectivement diffusés et selon la qualité choisie.

### 4.5 Sécurité, données et opérations

Le document identifie les domaines de sécurité, mais laisse les contrôles à spécifier. Il faut définir les rôles administratifs, la gestion des secrets, la durée des jetons, la révocation des sessions, la journalisation, la sauvegarde et la restauration, ainsi que la supervision des flux et paiements. Les URL de flux ne devraient pas être exposées comme des adresses permanentes publiques lorsque le fournisseur permet des accès temporaires.

La localisation automatique ne doit pas empêcher le choix manuel du pays. Il reste à préciser quelles données de localisation sont collectées et à quelle fin. Les règles de conservation et de suppression des données personnelles, ainsi que les obligations applicables, nécessitent une validation spécialisée pour les pays ciblés.

## 5. Risques principaux

| Risque | Effet possible | Réponse à préparer |
|---|---|---|
| Droits de diffusion non obtenus ou limités | Chaînes indisponibles, retrait de contenus ou lancement retardé | Registre des droits et validation contractuelle avant intégration |
| Coût du direct et du CDN sous-estimé | Pertes financières ou qualité dégradée lorsque l'audience augmente | Modèle de coût fondé sur le débit, les heures regardées et les connexions simultanées |
| Essais de cinq minutes répétables | Usage gratuit continu et baisse des conversions | Décider d'une règle claire et faire appliquer l'éligibilité par le serveur |
| Frais supérieurs aux revenus des petits forfaits | Offres courtes non rentables | Vérifier les frais par transaction et tester le catalogue de forfaits |
| Flux de qualité ou stabilité inégales | Coupures, démarrages lents et mauvaise expérience | Pilote de lecture avec chaque fournisseur et suivi de disponibilité |
| Paiement confirmé tardivement ou plusieurs fois | Accès erroné et litiges | Webhooks vérifiés, idempotence, états de transaction et rapprochement |
| Périmètre initial trop large | Retard, complexité et coûts difficiles à maîtriser | Livrer un parcours de bout en bout réduit avant l'expansion |

## 6. Proposition de première version

Développer une première version verticale qui valide le parcours complet d'un utilisateur en Côte d'Ivoire :

1. **Validation opérationnelle :** obtenir un petit ensemble de flux autorisés, confirmer leur disponibilité et tester leur lecture sur des réseaux mobiles réels.
2. **Socle backend :** comptes, catalogue ivoirien, statut gratuit/payant, offres, droits d'accès et journal des événements essentiels.
3. **Lecture et découverte :** lecteur HLS avec plusieurs qualités réellement disponibles ; règle de cinq minutes définie et vérifiée côté serveur.
4. **Paiement :** intégrer un prestataire de lancement dans son environnement de test, vérifier les notifications et n'activer l'abonnement qu'après confirmation.
5. **Application :** limiter les premiers écrans au catalogue, au lecteur, à la connexion, aux offres, au paiement, au profil et aux catégories prioritaires.
6. **Administration minimale :** permettre à un administrateur autorisé de modifier les chaînes, les offres et les statuts de flux sans intervention dans l'application mobile.
7. **Préparation au lancement :** mesurer démarrage, interruptions, consommation, erreurs de paiement et coûts de diffusion avant d'ouvrir à une audience plus large.

Les autres pays, les recommandations, la VOD, le replay, les profils multiples et les applications TV peuvent rester hors de cette première version, conformément au cahier des charges.

## 7. Architecture de départ à valider

L'architecture proposée dans le cahier peut servir de base : Flutter pour les applications, Next.js pour le back-office, FastAPI pour l'API, PostgreSQL pour les données métier, Redis pour le cache et les opérations temporaires, et HLS avec un CDN pour la livraison vidéo. L'API gère les droits et fournit des accès temporaires au lecteur ; le CDN distribue les segments vidéo.

PostgreSQL devrait rester la référence durable pour les utilisateurs, abonnements, transactions, catalogue et sessions nécessaires à l'audit. Redis peut accélérer le cache et les compteurs temporaires, mais ne devrait pas être l'unique registre d'une règle commerciale ou d'un paiement. Les intégrations de paiement et de vidéo doivent être isolées derrière des interfaces de fournisseur pour limiter le couplage.

Ce choix ne peut être finalisé sans connaître les sources des chaînes, les contraintes contractuelles, le budget, le volume visé et le niveau de service attendu.

## 8. Ordre de travail recommandé

| Étape | Résultat attendu |
|---|---|
| 1. Cadrage droits et fournisseurs | Liste de chaînes autorisées, sources vidéo et moyens de paiement disponibles |
| 2. Arbitrages produit | Règles d'essai, forfaits, accès par pays, appareils et simultanéité documentés |
| 3. Modèle technique et économique | Architecture validée, estimation de bande passante et coûts par scénario d'audience |
| 4. Prototype de diffusion | Lecture HLS, adaptation de qualité, mesures de démarrage et coupures |
| 5. MVP intégré | Application, backend, paiement de test et administration minimale sur un seul pays |
| 6. Validation de lancement | Scénarios fonctionnels, sécurité, réseau, charge et opérations validés avec des seuils définis |

## 9. Critères de préparation à la mise en production

Avant le lancement public, l'équipe devrait pouvoir démontrer que :

- chaque flux du catalogue dispose de droits et d'une source documentés ;
- les règles d'accès gratuit, d'essai et d'abonnement sont non ambiguës et vérifiées côté serveur ;
- les paiements ne sont activés qu'après confirmation vérifiée et ne produisent pas de doublons ;
- les chaînes gratuites, les offres et les flux peuvent être gérés par des administrateurs autorisés ;
- la lecture et la reprise après coupure ont été mesurées sur plusieurs profils de réseau ;
- le budget de diffusion a été estimé pour des scénarios réalistes d'utilisation ;
- les seuils de disponibilité, de performance, de sécurité et les procédures d'incident sont définis ;
- le dépôt contient les sources, la configuration d'installation, la documentation d'exploitation et les éléments nécessaires à la maintenance.

## Conclusion

Le cahier des charges décrit une plateforme ambitieuse et couvre les grandes fonctions attendues. Son principal enjeu n'est pas le choix d'un framework : c'est la faisabilité des droits et des flux, l'économie de la diffusion en direct, et la définition de règles commerciales qui résistent aux abus tout en restant simples pour l'utilisateur.

Le dossier de travail examiné ne fournit pas de code permettant de vérifier une réalisation existante. La prochaine décision utile est donc de sécuriser les sources autorisées et les paramètres économiques du pilote ivoirien, puis de figer les règles d'accès et de paiement avant le développement complet.
