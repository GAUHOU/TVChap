# CAHIER DES CHARGES FONCTIONNEL ET TECHNIQUE

# PROJET DE CONCEPTION ET DE DÉVELOPPEMENT D'UNE APPLICATION MOBILE DE TÉLÉVISION EN DIRECT

**Nom du projet :** À définir  
**Type de solution :** Application mobile de télévision en direct et plateforme de streaming  
**Plateformes cibles :** Android et iOS  
**Interface d'administration :** Application Web  
**Zone de lancement :** Côte d'Ivoire  
**Zone d'extension :** Afrique et international  
**Modèle économique :** Freemium avec abonnements payants  
**Version du document :** 1.0

---

# 1. PRÉSENTATION GÉNÉRALE DU PROJET

## 1.1. Contexte

Le projet consiste à concevoir et développer une application mobile permettant aux utilisateurs de regarder des chaînes de télévision en direct depuis leur smartphone, avec une consommation Internet optimisée et un système d'accès gratuit et payant.

L'application proposera des chaînes de télévision provenant de plusieurs pays, notamment les pays africains.

Chaque pays disposera de son propre catalogue de chaînes. Parmi celles-ci, cinq chaînes seront accessibles gratuitement et sans limitation de durée. Les autres chaînes seront accessibles grâce à un abonnement payant.

Afin de permettre aux utilisateurs de découvrir les chaînes payantes avant de souscrire à un abonnement, un système de visionnage gratuit de cinq minutes sera mis en place pour chaque nouvelle session de diffusion d'une chaîne payante.

La plateforme proposera plusieurs formules d'abonnement à petits prix, adaptées aux habitudes de consommation et aux capacités financières des utilisateurs.

Une attention particulière sera accordée à la consommation des données mobiles. L'application devra être optimisée pour fonctionner dans des conditions de connexion Internet variables, notamment avec les réseaux mobiles à faible débit.

L'ambition est de construire progressivement une plateforme panafricaine de télévision numérique accessible, économique et évolutive.

## 1.2. Objectif général

Développer une plateforme numérique permettant de regarder des chaînes de télévision nationales, africaines et internationales en direct, avec :

- Un accès gratuit à cinq chaînes par pays.
- Un système d'abonnement flexible et économique.
- Une période de découverte gratuite de cinq minutes pour les chaînes payantes.
- Une classification des chaînes par pays et par catégorie.
- Un système de paiement adapté aux moyens de paiement africains.
- Une diffusion vidéo optimisée pour les connexions Internet faibles.
- Un espace d'administration centralisé.
- Une architecture permettant d'ajouter progressivement de nouveaux pays et de nouvelles chaînes.

## 1.3. Objectifs spécifiques

La solution devra permettre de :

1. Regarder des chaînes de télévision en direct.
2. Accéder gratuitement aux cinq chaînes de base de chaque pays.
3. Accéder aux autres chaînes grâce à un abonnement.
4. Découvrir gratuitement les chaînes payantes pendant cinq minutes par nouvelle session.
5. Choisir un abonnement en fonction de sa durée et de son budget.
6. Regarder des chaînes de plusieurs pays depuis une seule application.
7. Classer les chaînes par catégories.
8. Rechercher des chaînes par nom, pays ou catégorie.
9. Ajouter des chaînes aux favoris.
10. Consulter les chaînes récemment regardées.
11. Réduire la consommation de données mobiles.
12. Adapter automatiquement la qualité vidéo à la connexion Internet.
13. Consulter sa consommation de données.
14. Effectuer des paiements électroniques.
15. Gérer son compte et ses abonnements.
16. Recevoir des notifications.
17. Administrer les pays, les chaînes, les abonnements et les utilisateurs depuis une interface Web.

---

# 2. DESCRIPTION GÉNÉRALE DE LA SOLUTION

La solution sera composée de trois grandes parties.

### 2.1. Application mobile

Destinée aux utilisateurs, elle permettra de :

- Parcourir les chaînes de télévision.
- Regarder les chaînes en direct.
- Découvrir les chaînes gratuites et payantes.
- Souscrire à un abonnement.
- Effectuer des paiements.
- Consulter son historique.
- Gérer ses favoris.
- Choisir son pays.
- Contrôler sa consommation Internet.
- Gérer son profil.

### 2.2. Backend et API

Le backend assurera la gestion centrale de la plateforme :

- Authentification.
- Gestion des utilisateurs.
- Gestion des pays.
- Gestion des chaînes.
- Gestion des catégories.
- Gestion des abonnements.
- Gestion des paiements.
- Gestion des droits d'accès.
- Gestion des sessions de visionnage.
- Gestion des cinq minutes gratuites.
- Gestion des statistiques.
- Gestion des notifications.
- Communication avec les services de diffusion vidéo.

### 2.3. Back-office d'administration Web

L'espace administrateur permettra de contrôler l'ensemble de la plateforme :

- Gestion des pays.
- Gestion des chaînes.
- Gestion des flux vidéo.
- Gestion des catégories.
- Gestion des abonnements.
- Gestion des utilisateurs.
- Gestion des transactions.
- Gestion des notifications.
- Consultation des statistiques.
- Gestion des administrateurs et des permissions.

---

# 3. SYSTÈME D'ACCÈS AUX CHAÎNES

Le système d'accès aux chaînes reposera sur trois niveaux.

## 3.1. Chaînes gratuites permanentes

Chaque pays disposera de cinq chaînes gratuites accessibles sans abonnement.

Ces chaînes seront définies et configurées depuis le back-office.

L'utilisateur pourra regarder ces chaînes sans limitation de durée.

Exemple pour la Côte d'Ivoire :

| N° | Chaîne | Statut |
|---|---|---|
| 1 | RTI 1 | Gratuit |
| 2 | RTI 2 | Gratuit |
| 3 | La 3 | Gratuit |
| 4 | NCI | Gratuit |
| 5 | Life TV | Gratuit |

Ces cinq chaînes constitueront le catalogue gratuit de base pour la Côte d'Ivoire.

Le système devra permettre de modifier les cinq chaînes gratuites sans intervention technique sur l'application.

Il devra également être possible de configurer cinq chaînes gratuites différentes pour chaque pays.

## 3.2. Chaînes payantes

Toutes les autres chaînes seront accessibles uniquement avec un abonnement actif, à l'exception de la période de découverte gratuite de cinq minutes.

Exemples pour la Côte d'Ivoire :

- 7info.
- A+ Ivoire.
- Al Bayane TV.
- Business 24.
- RTI Bouaké.
- Autres chaînes nationales.
- Chaînes thématiques.

Les chaînes payantes devront rester visibles dans le catalogue même lorsque l'utilisateur ne possède aucun abonnement.

Elles seront identifiées par un badge ou un symbole indiquant qu'un abonnement est nécessaire.

## 3.3. Système de découverte gratuite de cinq minutes

Cette fonctionnalité permettra aux utilisateurs sans abonnement de découvrir les chaînes payantes.

### Fonctionnement

1. L'utilisateur ouvre le catalogue des chaînes.
2. Il sélectionne une chaîne payante.
3. La lecture vidéo démarre immédiatement.
4. Un compte à rebours de cinq minutes est déclenché.
5. L'utilisateur regarde normalement la chaîne pendant cette période.
6. À la fin des cinq minutes, la diffusion est automatiquement interrompue.
7. Une fenêtre de souscription apparaît.
8. L'utilisateur peut choisir un abonnement ou quitter le lecteur.

### Exemple

| Action | Résultat |
|---|---|
| Ouverture de 7info | 5 minutes gratuites |
| Fin de la session | Lecture interrompue |
| Ouverture de A+ Ivoire | 5 nouvelles minutes |
| Ouverture de Business 24 | 5 nouvelles minutes |
| Ouverture de Al Bayane TV | 5 nouvelles minutes |
| Retour sur 7info | 5 nouvelles minutes selon la règle par nouvelle session |

### Règles de fonctionnement

- Les cinq minutes concernent uniquement les chaînes payantes.
- Les chaînes gratuites ne sont soumises à aucune limite de visionnage.
- Le compte à rebours commence lorsque la lecture effective de la vidéo démarre.
- Le temps passé à charger une vidéo ne doit pas être décompté.
- Si l'utilisateur quitte une chaîne, la session de découverte est clôturée.
- Une nouvelle session de découverte sur une chaîne payante déclenche une nouvelle période de cinq minutes.
- À la fin de la période, la lecture doit être bloquée.
- La fenêtre d'abonnement doit être affichée automatiquement.

Le système de contrôle devra être géré par le serveur afin d'éviter les manipulations de l'horloge du téléphone, la réinitialisation de l'application ou les tentatives de contournement du compte à rebours.

La règle des cinq minutes devra être configurable depuis le back-office.

---

# 4. GESTION DES PAYS

L'application devra permettre l'accès aux chaînes de plusieurs pays.

Chaque pays disposera d'un catalogue indépendant.

## 4.1. Pays à intégrer progressivement

La plateforme devra être conçue pour accueillir notamment :

- Côte d'Ivoire.
- Burkina Faso.
- Sénégal.
- Mali.
- Bénin.
- Togo.
- Ghana.
- Cameroun.
- Niger.
- Guinée.
- Gabon.
- Congo.
- République démocratique du Congo.
- Nigeria.
- Autres pays africains.
- Pays internationaux.

Cette liste n'est pas limitative.

## 4.2. Fonctionnement du catalogue par pays

Chaque pays disposera des éléments suivants :

- Nom du pays.
- Drapeau.
- Code du pays.
- Liste des chaînes.
- Cinq chaînes gratuites.
- Liste des chaînes payantes.
- Catégories disponibles.
- Langues principales.
- Statut d'activation.

## 4.3. Sélection du pays

L'utilisateur pourra :

- Sélectionner un pays.
- Consulter les chaînes disponibles.
- Voir les chaînes gratuites.
- Voir les chaînes payantes.
- Changer de pays à tout moment.

Le changement de pays ne devra pas supprimer son abonnement.

Un utilisateur situé en Côte d'Ivoire pourra donc consulter le catalogue du Sénégal, du Burkina Faso ou d'un autre pays.

Les cinq chaînes gratuites du pays sélectionné resteront accessibles sans abonnement.

Les autres chaînes seront soumises aux mêmes règles de découverte gratuite et d'abonnement.

## 4.4. Pays par défaut

Lors de la première utilisation, le pays pourra être proposé automatiquement en fonction de la localisation de l'utilisateur, avec possibilité de modification manuelle.

Pour la première version, la Côte d'Ivoire sera le pays de lancement et le catalogue initial.

---

# 5. CLASSIFICATION DES CHAÎNES PAR CATÉGORIE

Toutes les chaînes devront être organisées par catégorie.

## 5.1. Catégories principales

| Catégorie | Description |
|---|---|
| Généralistes | Chaînes proposant plusieurs types de programmes |
| Actualités | Informations nationales et internationales |
| Sports | Football, basketball et autres disciplines |
| Films et séries | Films, séries et téléfilms |
| Divertissement | Jeux, humour, téléréalité et émissions |
| Musique | Clips, concerts et émissions musicales |
| Religions | Programmes religieux et prédications |
| Éducation | Documentaires, sciences et apprentissage |
| Économie | Finance, commerce et actualité économique |
| Enfants | Dessins animés et programmes jeunesse |
| Culture | Culture, traditions et patrimoine |
| Cuisine | Émissions culinaires et gastronomie |

## 5.2. Gestion des catégories

Une chaîne pourra être associée à une ou plusieurs catégories.

L'administrateur pourra :

- Ajouter une catégorie.
- Modifier une catégorie.
- Supprimer une catégorie si elle n'est plus utilisée.
- Ajouter une image ou une icône.
- Associer plusieurs chaînes à une catégorie.
- Définir l'ordre d'affichage.
- Activer ou désactiver une catégorie.

## 5.3. Navigation par catégorie

L'utilisateur pourra accéder directement à une catégorie et consulter toutes les chaînes qui lui sont associées.

Les chaînes gratuites et payantes devront être distinguées visuellement.

---

# 6. SYSTÈME D'ABONNEMENT

L'application reposera sur un modèle d'abonnement flexible.

Les utilisateurs pourront choisir un forfait selon leur budget et leur durée de visionnage souhaitée.

## 6.1. Formules d'abonnement proposées

| Formule | Durée de validité | Prix |
|---|---:|---:|
| Mini | 2 heures | 50 FCFA |
| Découverte | 4 heures | 100 FCFA |
| Journalier | 24 heures | 200 FCFA |
| Hebdomadaire | 7 jours | 500 FCFA |
| Mensuel | 30 jours | 1 500 FCFA |
| Trimestriel | 90 jours | 4 000 FCFA |
| Semestriel | 180 jours | 7 000 FCFA |
| Annuel | 365 jours | 12 000 FCFA |

Les tarifs sont proposés à titre indicatif et devront être configurables depuis le back-office.

## 6.2. Fonctionnement des abonnements

Lorsqu'un utilisateur achète un abonnement :

1. Il sélectionne une formule.
2. Il choisit un moyen de paiement.
3. Il effectue le paiement.
4. Le système vérifie la transaction.
5. L'abonnement est activé après confirmation du paiement.
6. Les chaînes payantes deviennent accessibles.

## 6.3. Règles de validité

- L'abonnement commence après confirmation du paiement.
- La date et l'heure de début sont enregistrées.
- La date et l'heure d'expiration sont calculées automatiquement.
- Les chaînes payantes restent accessibles pendant toute la durée de validité.
- À expiration, l'accès aux chaînes payantes est automatiquement suspendu.
- Les cinq chaînes gratuites restent accessibles.
- L'utilisateur peut renouveler son abonnement.
- L'utilisateur peut consulter son historique d'abonnement.

La plateforme devra utiliser l'heure du serveur pour calculer les périodes de validité.

## 6.4. Gestion des renouvellements

Le système devra permettre :

- Le renouvellement d'un abonnement avant expiration.
- Le renouvellement après expiration.
- La consultation des abonnements précédents.
- L'affichage du temps restant.
- L'envoi d'une notification avant expiration.

Les règles de cumul des forfaits devront être configurables : activation immédiate ou prise d'effet après expiration du forfait en cours.

---

# 7. SYSTÈME DE PAIEMENT

La plateforme devra intégrer des solutions de paiement adaptées aux utilisateurs africains.

## 7.1. Moyens de paiement

Les moyens de paiement à prévoir pour la Côte d'Ivoire sont :

- Orange Money.
- MTN Mobile Money.
- Moov Money.
- Wave.
- Cartes bancaires.

D'autres moyens pourront être intégrés selon les pays.

## 7.2. Fonctionnement du paiement

1. L'utilisateur sélectionne son abonnement.
2. Le prix et la durée sont affichés.
3. Il sélectionne son moyen de paiement.
4. Il renseigne les informations nécessaires.
5. La transaction est initiée.
6. Le prestataire de paiement traite la demande.
7. Le serveur vérifie la confirmation de paiement.
8. L'abonnement est activé.
9. Une confirmation est affichée à l'utilisateur.

## 7.3. Gestion des transactions

Chaque transaction devra enregistrer :

- Identifiant de transaction.
- Utilisateur concerné.
- Formule achetée.
- Montant.
- Devise.
- Moyen de paiement.
- Date de création.
- Date de confirmation.
- Statut de transaction.
- Référence du prestataire.

Les statuts possibles seront :

- En attente.
- Réussie.
- Échouée.
- Annulée.
- Remboursée.

Le système devra éviter toute activation multiple d'un abonnement à la suite d'une même transaction.

## 7.4. Historique des paiements

L'utilisateur pourra consulter :

- Ses paiements.
- Les montants payés.
- Les dates.
- Les références.
- Les abonnements correspondants.
- Les statuts des transactions.

Il pourra également consulter les détails d'une transaction.

---

# 8. OPTIMISATION DE LA CONSOMMATION INTERNET

Cette partie constitue une exigence fondamentale du projet.

L'application devra être spécialement conçue pour les utilisateurs disposant de forfaits Internet limités et de connexions mobiles faibles ou instables.

L'objectif est de permettre de regarder la télévision avec une consommation de données maîtrisée, tout en maintenant la meilleure fluidité possible selon le réseau disponible.

## 8.1. Qualité vidéo adaptative

L'application devra intégrer un système d'adaptation automatique de la qualité vidéo.

Le système devra analyser les conditions de diffusion et sélectionner une qualité adaptée.

### Qualités vidéo proposées

| Niveau | Résolution | Débit indicatif |
|---|---|---|
| Ultra économique | 144p | 80 à 120 Kbit/s |
| Très économique | 240p | 150 à 250 Kbit/s |
| Économique | 360p | 250 à 450 Kbit/s |
| Standard | 480p | 500 à 800 Kbit/s |
| HD | 720p | 1 à 2 Mbit/s |
| Full HD | 1080p | 2 à 4 Mbit/s |

Ces valeurs constituent des objectifs de conception et devront être validées par des tests de diffusion réels.

## 8.2. Mode automatique

En mode automatique :

- L'application détecte les conditions du réseau.
- Elle sélectionne une qualité adaptée.
- Elle réduit la qualité lorsque le débit diminue.
- Elle augmente progressivement la qualité lorsque le débit s'améliore.
- Elle évite les changements de qualité trop fréquents.
- Elle privilégie la continuité de lecture plutôt que la qualité maximale.

## 8.3. Mode manuel

L'utilisateur pourra choisir lui-même sa qualité vidéo.

Les choix disponibles seront :

- 144p.
- 240p.
- 360p.
- 480p.
- 720p.
- 1080p.

Les qualités non disponibles pour une chaîne devront être désactivées ou signalées.

## 8.4. Mode économie de données

Une option « Économiseur de données » devra être intégrée aux paramètres.

Lorsqu'elle est activée :

- La qualité vidéo sera limitée à 144p ou 240p.
- Les aperçus vidéo seront désactivés ou réduits.
- Les images seront optimisées.
- Les téléchargements inutiles seront évités.
- Les actualisations non essentielles seront limitées.
- Les animations consommatrices de données seront réduites.
- Les requêtes réseau seront optimisées.

L'utilisateur pourra activer ou désactiver ce mode à tout moment.

## 8.5. Diffusion avec une connexion Internet faible

La solution devra utiliser un système de diffusion adaptative HLS (HTTP Live Streaming).

Le lecteur devra :

1. Recevoir les informations de qualité disponibles.
2. Sélectionner la variante adaptée au réseau.
3. Télécharger progressivement les segments vidéo.
4. Précharger une petite quantité de vidéo.
5. Réduire automatiquement la qualité en cas de ralentissement.
6. Reprendre la qualité supérieure lorsque le réseau le permet.

L'application devra fonctionner correctement avec des connexions 2G lorsque le débit réel est suffisant pour la qualité minimale, ainsi qu'avec les connexions 3G, 4G et 5G.

Aucune lecture continue ne pourra être garantie lorsque le débit est inférieur au débit nécessaire à la qualité minimale.

## 8.6. Système de buffer intelligent

Le lecteur devra intégrer un mécanisme de mise en mémoire tampon.

Fonctionnalités :

- Préchargement de quelques secondes de vidéo.
- Adaptation de la taille du buffer selon la stabilité du réseau.
- Conservation des segments déjà téléchargés.
- Réduction des interruptions.
- Reprise automatique après une courte coupure.
- Affichage d'un indicateur de chargement lorsque le buffer est vide.

Une durée de préchargement indicative de 10 à 20 secondes pourra être utilisée et ajustée après les tests.

## 8.7. Gestion des interruptions réseau

En cas de coupure Internet :

- La vidéo continue tant que le buffer contient des données.
- Le lecteur affiche un indicateur de connexion.
- L'application tente automatiquement de rétablir la lecture.
- Elle réduit la qualité si nécessaire.
- Elle reprend la diffusion lorsque la connexion revient.
- Elle évite de redémarrer inutilement toute la session.

## 8.8. Choix du mode de consommation

Quatre modes seront proposés :

| Mode | Fonctionnement |
|---|---|
| Ultra économique | Qualité minimale |
| Économique | Jusqu'à 240p |
| Normal | Jusqu'à 480p |
| Haute qualité | Jusqu'à 720p ou 1080p |
| Automatique | Adaptation selon le réseau |

## 8.9. Suivi de la consommation Internet

L'application devra calculer la consommation de données pendant les sessions de visionnage.

Exemple :

| Information | Valeur |
|---|---:|
| Temps de visionnage | 45 minutes |
| Données consommées | 85 Mo |
| Qualité moyenne | 240p |
| Consommation moyenne | 1,9 Mo/min |

L'utilisateur pourra consulter :

- Sa consommation par session.
- Sa consommation journalière.
- Sa consommation mensuelle.
- Le temps total de visionnage.
- La qualité vidéo utilisée.
- La consommation moyenne par minute.

Les mesures devront être présentées comme des estimations lorsque le système ne peut pas distinguer précisément le trafic vidéo des autres échanges réseau.

## 8.10. Technologies de compression vidéo

La plateforme devra prendre en charge plusieurs codecs selon les possibilités techniques :

- H.264/AVC.
- H.265/HEVC lorsque les appareils et les lecteurs le prennent en charge.
- Autres codecs adaptés à l'évolution des équipements.

Le H.265 pourra être utilisé pour réduire le débit nécessaire à qualité comparable.

Le H.264 devra être conservé pour assurer une compatibilité étendue.

L'encodage devra produire plusieurs qualités vidéo pour chaque flux lorsque les droits et les caractéristiques de la source le permettent.

## 8.11. Infrastructure de diffusion

La plateforme devra prévoir :

- Des serveurs de traitement vidéo.
- Des systèmes d'encodage.
- Des flux HLS adaptatifs.
- Des serveurs de diffusion.
- Un CDN pour distribuer les contenus.
- Une surveillance de la disponibilité des flux.
- Un mécanisme de basculement lorsque plusieurs sources autorisées existent.

Une attention particulière devra être accordée à la proximité des serveurs et des CDN avec les utilisateurs africains.

---

# 9. FONCTIONNALITÉS DE L'APPLICATION MOBILE

## 9.1. Écran Splash

Au lancement :

- Affichage du logo.
- Animation de démarrage.
- Vérification de la disponibilité du service.
- Chargement des paramètres nécessaires.
- Redirection vers l'accueil.

## 9.2. Onboarding

Lors de la première ouverture, une présentation des principales fonctionnalités sera proposée.

Les écrans présenteront :

1. La télévision en direct.
2. Les chaînes gratuites.
3. Les abonnements accessibles.
4. L'accès aux chaînes de plusieurs pays.
5. L'économie de données Internet.

L'utilisateur pourra passer cette présentation.

## 9.3. Accueil

L'accueil constituera le principal espace de navigation.

Il devra afficher :

- Le pays actuellement sélectionné.
- Une barre de recherche.
- Les chaînes gratuites.
- Les chaînes populaires.
- Les chaînes recommandées.
- Les catégories.
- Les chaînes récemment regardées.
- Les chaînes disponibles par abonnement.
- Une mise en avant des offres d'abonnement.

Les contenus devront être organisés de manière claire et attractive.

## 9.4. Liste des chaînes

Une page permettra de consulter toutes les chaînes disponibles.

Fonctionnalités :

- Affichage des logos.
- Affichage des noms.
- Affichage des pays.
- Affichage des catégories.
- Identification des chaînes gratuites.
- Identification des chaînes payantes.
- Indication des chaînes en direct.
- Accès direct au lecteur.

## 9.5. Recherche

L'utilisateur pourra rechercher une chaîne par :

- Nom.
- Pays.
- Catégorie.

Les résultats devront distinguer les chaînes gratuites des chaînes payantes.

## 9.6. Lecteur TV

Le lecteur devra proposer :

- Lecture vidéo en direct.
- Pause et reprise lorsque le flux et les droits le permettent.
- Mode plein écran.
- Mode paysage.
- Réglage du volume.
- Affichage du nom de la chaîne.
- Affichage du logo.
- Affichage du pays.
- Affichage de la catégorie.
- Sélection de la qualité vidéo.
- Affichage du mode économie de données.
- Gestion des erreurs.
- Reconnexion automatique.
- Indicateur de chargement.
- Gestion du buffer.

Pour les chaînes payantes :

- Affichage du compte à rebours gratuit de cinq minutes.
- Interruption automatique à expiration.
- Affichage de la fenêtre d'abonnement.

Pour les utilisateurs abonnés :

- Accès normal aux chaînes payantes.
- Absence de compte à rebours de découverte.

## 9.7. Fenêtre d'abonnement

À la fin des cinq minutes gratuites, une fenêtre devra s'afficher.

Elle présentera :

- Le nom de la chaîne.
- Un message invitant l'utilisateur à s'abonner.
- Les différentes formules disponibles.
- Les prix.
- Les durées.
- Un bouton « S'abonner maintenant ».
- Un bouton permettant de revenir au catalogue.

## 9.8. Favoris

L'utilisateur pourra :

- Ajouter une chaîne aux favoris.
- Retirer une chaîne des favoris.
- Consulter ses chaînes favorites.
- Accéder rapidement à une chaîne favorite.

Les favoris devront être conservés dans le compte utilisateur afin d'être retrouvés sur un autre appareil.

## 9.9. Historique

L'application devra enregistrer les chaînes récemment regardées.

Informations à conserver :

- Chaîne.
- Pays.
- Date.
- Heure.
- Durée de visionnage.

L'utilisateur pourra effacer son historique.

L'historique devra être séparé des sessions de découverte gratuites, qui nécessitent une gestion technique spécifique.

## 9.10. Profil utilisateur

L'utilisateur pourra :

- Consulter ses informations.
- Modifier son nom.
- Modifier son adresse e-mail.
- Modifier son numéro de téléphone.
- Modifier sa photo de profil.
- Changer son mot de passe.
- Consulter son abonnement.
- Consulter ses paiements.
- Consulter sa consommation Internet.
- Se déconnecter.
- Supprimer son compte.

## 9.11. Notifications

L'application devra envoyer des notifications concernant :

- L'expiration prochaine d'un abonnement.
- L'expiration d'un abonnement.
- La confirmation d'un paiement.
- L'échec d'un paiement.
- Les nouvelles chaînes.
- Les nouvelles offres.
- Les actualités de la plateforme.
- Les opérations de maintenance.
- Les informations importantes du service.

L'utilisateur pourra gérer ses préférences de notification.

---

# 10. ESPACE ABONNEMENT DE L'APPLICATION

Une page spécifique permettra de gérer les abonnements.

Elle devra afficher :

- Le forfait actuel.
- Le prix payé.
- La date d'activation.
- La date d'expiration.
- Le temps restant.
- Le statut de l'abonnement.

Statuts possibles :

- Aucun abonnement.
- Actif.
- Expiré.
- En attente de paiement.
- Suspendu.

L'utilisateur pourra consulter toutes les offres disponibles et sélectionner une nouvelle formule.

---

# 11. ESPACE ADMINISTRATEUR WEB

L'espace administrateur sera une interface Web sécurisée permettant de gérer la totalité de la plateforme.

## 11.1. Tableau de bord

Le tableau de bord présentera :

- Nombre total d'utilisateurs.
- Nombre d'utilisateurs actifs.
- Nombre d'abonnés.
- Nombre d'utilisateurs gratuits.
- Nombre d'abonnements actifs.
- Nombre d'abonnements expirés.
- Nombre de chaînes.
- Nombre de pays.
- Nombre de sessions de visionnage.
- Nombre de paiements.
- Revenus générés.

Des graphiques permettront de suivre l'évolution :

- Des inscriptions.
- Des abonnements.
- Des revenus.
- Des chaînes les plus regardées.
- Des pays les plus actifs.
- Des moyens de paiement utilisés.

## 11.2. Gestion des pays

L'administrateur pourra :

- Ajouter un pays.
- Modifier un pays.
- Supprimer ou archiver un pays.
- Ajouter un drapeau.
- Définir le code du pays.
- Activer ou désactiver un pays.
- Consulter les chaînes du pays.
- Définir les cinq chaînes gratuites.
- Configurer les catégories disponibles.

La plateforme devra empêcher qu'un pays actif soit publié sans configuration cohérente de son catalogue gratuit.

## 11.3. Gestion des chaînes

L'administrateur pourra :

- Ajouter une chaîne.
- Modifier une chaîne.
- Supprimer ou archiver une chaîne.
- Ajouter un logo.
- Définir le nom.
- Définir le pays.
- Définir la description.
- Définir les catégories.
- Définir le statut gratuit ou payant.
- Définir le flux vidéo.
- Configurer les qualités disponibles.
- Activer ou désactiver une chaîne.
- Tester le fonctionnement d'un flux.
- Consulter la disponibilité d'une chaîne.

Informations d'une chaîne :

- Identifiant.
- Nom.
- Logo.
- Description.
- Pays.
- Catégories.
- Type d'accès.
- URL du flux autorisé.
- Type de diffusion.
- Qualités disponibles.
- Statut.
- Date de création.
- Date de modification.

Les URL des flux devront être protégées et ne devront pas être exposées inutilement aux utilisateurs.

## 11.4. Gestion des flux vidéo

Une interface permettra de :

- Ajouter une source vidéo.
- Modifier une source.
- Tester un flux.
- Activer une source.
- Désactiver une source.
- Consulter son état.
- Associer plusieurs sources de secours lorsque cela est autorisé.
- Surveiller les erreurs.
- Consulter les dernières vérifications.

L'administrateur devra pouvoir identifier rapidement les chaînes dont la diffusion ne fonctionne plus.

## 11.5. Gestion des catégories

Fonctionnalités :

- Ajouter une catégorie.
- Modifier une catégorie.
- Supprimer une catégorie.
- Ajouter une image.
- Modifier l'ordre.
- Associer des chaînes.
- Activer ou désactiver une catégorie.

## 11.6. Gestion des abonnements

L'administrateur pourra :

- Créer un forfait.
- Modifier un forfait.
- Supprimer ou archiver un forfait.
- Définir un prix.
- Définir une durée.
- Définir une devise.
- Activer ou désactiver un forfait.
- Consulter les abonnements.
- Consulter les renouvellements.
- Consulter les abonnements expirés.

Les règles de validité et de cumul devront être configurables.

## 11.7. Gestion des utilisateurs

L'administrateur pourra :

- Consulter les utilisateurs.
- Rechercher un utilisateur.
- Consulter son profil.
- Consulter son abonnement.
- Consulter ses transactions.
- Consulter son historique de visionnage.
- Consulter ses sessions de découverte.
- Suspendre un compte.
- Réactiver un compte.
- Consulter sa date d'inscription.

Les actions sensibles devront être journalisées.

## 11.8. Gestion des paiements

L'administrateur pourra :

- Consulter les transactions.
- Rechercher une transaction.
- Filtrer par période.
- Filtrer par moyen de paiement.
- Filtrer par statut.
- Consulter les détails.
- Identifier les transactions échouées.
- Identifier les transactions en attente.
- Consulter les références des prestataires.

Une réconciliation avec les prestataires de paiement devra permettre de détecter les incohérences entre les paiements reçus et les abonnements activés.

## 11.9. Gestion des notifications

L'administrateur pourra :

- Créer une notification.
- Modifier une notification.
- Envoyer une notification.
- Programmer une notification.
- Cibler tous les utilisateurs.
- Cibler les utilisateurs d'un pays.
- Cibler les utilisateurs abonnés.
- Cibler les utilisateurs non abonnés.
- Consulter l'historique des notifications.

## 11.10. Gestion des administrateurs

Le système devra permettre de créer plusieurs comptes administrateurs avec des permissions différentes.

Exemples de rôles :

- Super administrateur.
- Administrateur général.
- Gestionnaire des chaînes.
- Gestionnaire des abonnements.
- Gestionnaire des paiements.
- Support client.
- Analyste.

Chaque rôle disposera uniquement des autorisations nécessaires.

## 11.11. Journalisation des activités

Le back-office devra enregistrer les actions importantes :

- Connexion administrateur.
- Création d'une chaîne.
- Modification d'un flux.
- Modification d'un abonnement.
- Modification d'un pays.
- Suspension d'un utilisateur.
- Modification d'un paramètre.
- Opérations financières administratives.

Chaque journal devra comporter l'administrateur concerné, l'action, la date et les informations nécessaires à l'audit.

---

# 12. ARCHITECTURE TECHNIQUE

L'architecture devra être modulaire, sécurisée, évolutive et capable de supporter une augmentation progressive du nombre d'utilisateurs.

## 12.1. Technologies proposées

| Composant | Technologie |
|---|---|
| Application mobile | Flutter |
| Interface administrateur | Next.js |
| Backend/API | Python FastAPI |
| Base de données | PostgreSQL |
| Cache et sessions | Redis |
| Stockage des médias | MinIO ou stockage compatible S3 |
| Diffusion vidéo | HLS |
| Traitement vidéo | FFmpeg |
| Notifications | Firebase Cloud Messaging |
| Authentification | JWT avec renouvellement sécurisé |
| Distribution vidéo | CDN |
| Conteneurisation | Docker |
| Serveur | Linux |

Ces technologies constituent une architecture de référence. Les choix définitifs devront être validés pendant l'étude technique.

## 12.2. Architecture mobile

L'application Flutter devra être organisée en modules :

- Authentification.
- Accueil.
- Pays.
- Chaînes.
- Catégories.
- Lecteur vidéo.
- Abonnements.
- Paiements.
- Favoris.
- Historique.
- Profil.
- Notifications.
- Paramètres.
- Consommation Internet.

## 12.3. Architecture backend

Le backend devra être organisé autour de modules indépendants :

- Authentification.
- Utilisateurs.
- Pays.
- Chaînes.
- Catégories.
- Flux vidéo.
- Abonnements.
- Paiements.
- Sessions de visionnage.
- Découverte gratuite.
- Statistiques.
- Notifications.
- Administration.
- Journalisation.

## 12.4. Base de données

PostgreSQL sera utilisé pour conserver les informations structurées.

Les principales entités seront :

- Utilisateurs.
- Rôles.
- Permissions.
- Pays.
- Chaînes.
- Catégories.
- Associations chaînes-catégories.
- Sources vidéo.
- Qualités vidéo.
- Forfaits.
- Abonnements.
- Transactions.
- Moyens de paiement.
- Sessions de visionnage.
- Sessions de découverte.
- Favoris.
- Historique.
- Notifications.
- Journaux administratifs.

Redis pourra être utilisé pour les données temporaires, le cache et certaines informations de session.

---

# 13. SÉCURITÉ DE LA PLATEFORME

La sécurité devra être intégrée dès la conception.

## 13.1. Authentification

- Inscription sécurisée.
- Connexion sécurisée.
- Gestion des mots de passe.
- Récupération de compte.
- Gestion des sessions.
- Renouvellement des jetons.
- Déconnexion.

## 13.2. Sécurité des paiements

- Vérification des transactions côté serveur.
- Protection contre les paiements multiples.
- Vérification des notifications des prestataires.
- Protection des références de transaction.
- Journalisation des opérations.
- Aucun stockage des codes secrets Mobile Money.

## 13.3. Protection des flux vidéo

- Protection des URL des flux.
- Jetons d'accès temporaires lorsque les fournisseurs le permettent.
- Contrôle des droits de diffusion.
- Limitation des accès non autorisés.
- Protection contre le partage abusif des accès.
- Utilisation de mécanismes DRM lorsque les contrats de diffusion l'exigent.

## 13.4. Protection du système d'abonnement

Le contrôle des droits d'accès devra être effectué par le backend.

L'application mobile ne devra pas être la seule responsable de la vérification des abonnements ou de la durée des cinq minutes gratuites.

## 13.5. Protection des données personnelles

La plateforme devra :

- Limiter la collecte des données.
- Protéger les informations personnelles.
- Chiffrer les communications.
- Sécuriser les données sensibles.
- Prévoir la suppression des comptes.
- Gérer les droits d'accès aux informations.
- Respecter les réglementations applicables dans les pays de commercialisation.

---

# 14. DROITS DE DIFFUSION ET GESTION DES CONTENUS

La plateforme devra diffuser uniquement des chaînes et des contenus pour lesquels les autorisations nécessaires ont été obtenues.

Le fait qu'une chaîne soit accessible gratuitement sur Internet ne donne pas automatiquement le droit de la rediffuser dans une application commerciale.

Pour chaque chaîne, il faudra vérifier :

- L'autorisation de retransmission.
- Les droits territoriaux.
- Les droits commerciaux.
- Les conditions d'utilisation du flux.
- Les restrictions éventuelles.
- Les conditions de monétisation.

L'administrateur devra pouvoir enregistrer les informations relatives aux autorisations et aux contrats de diffusion.

La plateforme devra pouvoir désactiver rapidement une chaîne en cas de retrait d'autorisation ou de problème juridique.

---

# 15. PERFORMANCES ET DISPONIBILITÉ

La solution devra être conçue pour supporter un nombre croissant d'utilisateurs.

Exigences :

- Chargement rapide des écrans.
- Navigation fluide.
- Démarrage rapide des vidéos.
- Adaptation au débit Internet.
- Gestion des connexions simultanées.
- Mise en cache des données non sensibles.
- Surveillance des serveurs.
- Surveillance des flux.
- Gestion des erreurs.
- Sauvegardes régulières.
- Possibilité d'augmenter les ressources serveur.

Les performances devront être évaluées avec différents profils de connexion et différents nombres d'utilisateurs simultanés.

---

# 16. EXIGENCES RELATIVES À L'INTERFACE UTILISATEUR

L'application devra proposer une interface moderne, intuitive et accessible.

Principes de conception :

- Design moderne.
- Navigation simple.
- Présentation attractive des chaînes.
- Logos et drapeaux.
- Identification claire des chaînes gratuites et payantes.
- Couleurs cohérentes.
- Boutons suffisamment visibles.
- Interface responsive.
- Mode clair et possibilité de mode sombre.
- Messages d'erreur compréhensibles.
- Indicateurs de chargement.
- Affichage adapté aux différents formats de smartphones.

La priorité sera donnée à la simplicité d'utilisation et à la rapidité d'accès aux chaînes.

---

# 17. GESTION DES ERREURS ET DES INCIDENTS

L'application devra prévoir plusieurs situations :

| Situation | Comportement attendu |
|---|---|
| Connexion absente | Afficher un message de connexion indisponible |
| Connexion faible | Réduire automatiquement la qualité |
| Flux indisponible | Afficher un message et tenter une reconnexion |
| Paiement échoué | Afficher le motif disponible et proposer une nouvelle tentative |
| Abonnement expiré | Bloquer les chaînes payantes |
| Session gratuite terminée | Interrompre la vidéo et proposer un abonnement |
| Erreur serveur | Afficher un message adapté |
| Application interrompue | Restaurer l'état de navigation lorsque possible |
| Maintenance | Afficher une notification ou un message de maintenance |

---

# 18. TESTS ET VALIDATION

Avant le lancement, la plateforme devra faire l'objet de tests complets.

## 18.1. Tests fonctionnels

- Inscription.
- Connexion.
- Consultation des chaînes.
- Sélection du pays.
- Navigation par catégorie.
- Lecture des chaînes gratuites.
- Lecture des chaînes payantes.
- Décompte des cinq minutes.
- Interruption après cinq minutes.
- Activation des abonnements.
- Expiration des abonnements.
- Paiements.
- Favoris.
- Historique.
- Notifications.

## 18.2. Tests réseau

Tester l'application avec :

- Connexion 2G lorsque le débit le permet.
- Connexion 3G.
- Connexion 4G.
- Connexion 5G.
- Connexion instable.
- Coupures temporaires.
- Débit très faible.
- Changement de réseau.

## 18.3. Tests de consommation

Vérifier :

- La consommation par qualité vidéo.
- Le fonctionnement du mode économique.
- L'efficacité du buffer.
- L'adaptation automatique.
- Le comportement après une coupure.
- La consommation des données hors lecture vidéo.

## 18.4. Tests de sécurité

- Protection des comptes.
- Protection des paiements.
- Protection des sessions.
- Contrôle des abonnements.
- Protection contre le contournement des cinq minutes.
- Protection des flux.
- Gestion des permissions administratives.

## 18.5. Tests de charge

Simuler plusieurs utilisateurs regardant simultanément différentes chaînes.

Vérifier :

- La capacité des serveurs.
- La stabilité des API.
- La disponibilité des flux.
- Les performances du CDN.
- La gestion des connexions simultanées.

---

# 19. LIVRABLES ATTENDUS

Le prestataire ou l'équipe de développement devra fournir :

1. Le code source complet de l'application mobile.
2. Le code source complet du backend.
3. Le code source du back-office Web.
4. La base de données et ses migrations.
5. La documentation technique.
6. La documentation des API.
7. La documentation d'installation.
8. Les configurations de déploiement.
9. Les interfaces et maquettes UI/UX.
10. Les fichiers graphiques et logos produits dans le cadre du projet.
11. Les scripts de déploiement.
12. Les tests automatisés disponibles.
13. Les accès administrateurs initiaux.
14. Les informations nécessaires à la maintenance.
15. Les versions Android et iOS prêtes pour publication, selon le périmètre contractuel.

Les comptes et contrats des fournisseurs de diffusion vidéo et de paiement devront être clairement identifiés et documentés.

---

# 20. PHASAGE DU PROJET

Le projet pourra être développé progressivement.

## PHASE 1 : ÉTUDE ET CONCEPTION

- Analyse des besoins.
- Définition de l'architecture.
- Étude des fournisseurs de flux vidéo.
- Étude des moyens de paiement.
- Définition des règles d'abonnement.
- Conception de la base de données.
- Conception des maquettes UI/UX.

## PHASE 2 : DÉVELOPPEMENT DU BACKEND

- Authentification.
- Gestion des utilisateurs.
- Gestion des pays.
- Gestion des chaînes.
- Gestion des catégories.
- Gestion des abonnements.
- Gestion des paiements.
- Gestion des sessions.
- Gestion des cinq minutes gratuites.
- API.

## PHASE 3 : DÉVELOPPEMENT DE L'APPLICATION MOBILE

- Écrans de démarrage.
- Onboarding.
- Accueil.
- Catalogue.
- Pays.
- Catégories.
- Lecteur vidéo.
- Abonnements.
- Paiements.
- Profil.
- Favoris.
- Historique.
- Notifications.
- Optimisation Internet.

## PHASE 4 : DÉVELOPPEMENT DU BACK-OFFICE

- Tableau de bord.
- Gestion des pays.
- Gestion des chaînes.
- Gestion des flux.
- Gestion des catégories.
- Gestion des forfaits.
- Gestion des utilisateurs.
- Gestion des transactions.
- Gestion des administrateurs.
- Statistiques.

## PHASE 5 : INTÉGRATIONS

- Intégration des flux vidéo.
- Intégration HLS.
- Intégration du système de paiement.
- Intégration des notifications.
- Intégration du CDN.
- Configuration des serveurs.

## PHASE 6 : TESTS ET VALIDATION

- Tests fonctionnels.
- Tests de lecture vidéo.
- Tests réseau.
- Tests de consommation.
- Tests de sécurité.
- Tests de charge.
- Corrections.

## PHASE 7 : DÉPLOIEMENT

- Déploiement du backend.
- Déploiement du back-office.
- Publication Android.
- Publication iOS.
- Configuration de la supervision.
- Formation à l'administration.
- Mise en production.

---

# 21. PÉRIMÈTRE DE LA PREMIÈRE VERSION

Pour le lancement initial, la première version devra être centrée sur la Côte d'Ivoire.

Elle comprendra :

### Application mobile

- Inscription et connexion.
- Cinq chaînes gratuites.
- Catalogue des chaînes payantes.
- Découverte gratuite de cinq minutes.
- Lecteur TV.
- Catégories.
- Recherche.
- Favoris.
- Historique.
- Abonnements.
- Paiements.
- Profil.
- Notifications.
- Gestion de la consommation Internet.
- Qualité vidéo adaptative.

### Back-office

- Gestion des administrateurs.
- Gestion des utilisateurs.
- Gestion des chaînes.
- Gestion des cinq chaînes gratuites.
- Gestion des flux vidéo.
- Gestion des catégories.
- Gestion des abonnements.
- Gestion des paiements.
- Statistiques.
- Notifications.

### Pays

- Côte d'Ivoire comme premier catalogue opérationnel.
- Architecture permettant l'ajout d'autres pays sans modification majeure de l'application.

Les autres pays seront intégrés progressivement, selon la disponibilité des chaînes et des autorisations de diffusion.

---

# 22. ÉVOLUTIONS FUTURES ENVISAGÉES

L'architecture devra permettre d'intégrer ultérieurement :

- Les chaînes internationales.
- Les programmes TV et guides électroniques (EPG).
- Les horaires des émissions.
- Les rappels de programmes.
- Les notifications avant le début d'une émission.
- Le replay TV lorsque les droits le permettent.
- La télévision à la demande (VOD).
- Les films et séries.
- Les émissions enregistrées avec autorisation.
- Les profils multiples.
- Les recommandations personnalisées.
- Les abonnements familiaux.
- Les offres promotionnelles.
- Les codes promotionnels.
- Les abonnements sponsorisés.
- Les offres partenaires.
- Les statistiques avancées.
- Les applications pour Android TV et téléviseurs connectés.
- La diffusion sur écran externe lorsque les droits le permettent.

Ces fonctionnalités ne devront pas être considérées comme obligatoires pour la première version, mais l'architecture devra pouvoir les accueillir.

---

# 23. CONTRAINTES ET POINTS DE VIGILANCE

Les points suivants devront être pris en compte avant et pendant le développement :

1. Obtenir les droits de retransmission des chaînes.
2. Identifier les fournisseurs de flux vidéo autorisés.
3. Vérifier la disponibilité des chaînes dans chaque pays.
4. Prévoir des serveurs capables de supporter les connexions simultanées.
5. Optimiser la consommation des données mobiles.
6. Garantir la sécurité des paiements.
7. Éviter le contournement des abonnements.
8. Éviter le contournement du système des cinq minutes.
9. Protéger les URL des flux.
10. Prévoir les coûts de bande passante et de CDN.
11. Prévoir les frais des prestataires de paiement.
12. Respecter les réglementations relatives aux données personnelles.
13. Prévoir la maintenance des flux vidéo.
14. Vérifier les restrictions territoriales.
15. Prévoir une supervision permanente des services de diffusion.

**Important :** la diffusion vidéo en direct représente généralement le poste de coût technique le plus important. Le dimensionnement des serveurs et du CDN devra donc être réalisé à partir d'une estimation du nombre d'utilisateurs simultanés, de la qualité vidéo et du volume de consommation.

---

# 24. CRITÈRES DE RÉCEPTION DU PROJET

Le projet sera considéré comme fonctionnellement conforme lorsque les points suivants auront été validés :

- Un utilisateur peut créer un compte et se connecter.
- Il peut accéder aux cinq chaînes gratuites de Côte d'Ivoire.
- Il peut consulter les chaînes payantes.
- Il peut regarder une chaîne payante pendant cinq minutes sans abonnement.
- La lecture s'arrête automatiquement après les cinq minutes.
- Une nouvelle session de découverte bénéficie de la règle des cinq minutes.
- Un utilisateur abonné peut regarder les chaînes payantes autorisées.
- L'abonnement expire automatiquement à la date prévue.
- Les chaînes gratuites restent accessibles après expiration.
- L'utilisateur peut changer de pays.
- Il peut consulter les chaînes par catégorie.
- Il peut effectuer un paiement.
- L'abonnement est activé après confirmation du paiement.
- Il peut consulter ses transactions.
- Le lecteur adapte la qualité vidéo au réseau.
- Le mode économie de données fonctionne.
- La consommation Internet est suivie.
- Le lecteur gère les interruptions réseau.
- L'administrateur peut gérer les pays et les chaînes.
- L'administrateur peut configurer les cinq chaînes gratuites.
- L'administrateur peut créer et modifier les forfaits.
- L'administrateur peut consulter les utilisateurs et les transactions.
- Les fonctions essentielles ont été testées sur plusieurs appareils et conditions réseau.

---

# 25. CONCLUSION

Le projet vise à mettre en place une plateforme panafricaine de télévision numérique permettant aux utilisateurs de regarder facilement des chaînes nationales, africaines et internationales depuis leurs smartphones.

La solution reposera sur un modèle économique accessible, combinant cinq chaînes gratuites par pays, un système de découverte gratuite de cinq minutes pour les chaînes payantes et des abonnements à petits prix.

Une attention particulière sera accordée à l'optimisation de la consommation Internet afin de permettre aux utilisateurs disposant de connexions limitées de profiter du service dans les meilleures conditions possibles.

La plateforme devra être évolutive, sécurisée, performante et administrable depuis une interface Web centralisée.

Le lancement sera effectué en Côte d'Ivoire, avec une architecture permettant une extension progressive à d'autres pays.

**L'objectif final est de construire une plateforme de télévision accessible, économique et panafricaine, capable de réunir plusieurs chaînes de télévision au sein d'une seule application.**