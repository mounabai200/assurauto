# Architecture AssurAuto

## 1. Objectif et périmètre

AssurAuto centralise la déclaration et le suivi d'un sinistre automobile. Les deux rôles sont l'assuré et le gestionnaire. ClaimAssist est un moteur de règles métier déterministe exécuté par l'API : il aide à remplir une déclaration, vérifie les informations et pièces requises, puis explique les prochaines étapes. Il ne prend aucune décision d'indemnisation à la place du gestionnaire.

## 2. Vue d'ensemble

```text
┌──────────────────────────┐       HTTPS / JSON       ┌──────────────────────────┐
│ Expo / React Native       │ ──────────────────────▶ │ API REST Express         │
│ apps/frontend             │                         │ apps/backend             │
│                           │                         │                          │
│ Écrans et navigation      │                         │ Authentification / rôles │
│ Features métier           │                         │ Services métier          │
│ Client API                │                         │ ClaimAssist (règles)      │
└──────────────────────────┘                         └────────────┬─────────────┘
                                                                  │
                                                       ┌──────────▼───────────┐
                                                       │ SQL Server            │
                                                       │ utilisateurs, véhicules│
                                                       │ sinistres, événements │
                                                       └──────────────────────┘
                                                                  │
                                                       Stockage privé des pièces
                                                       (adaptateur interchangeable)
```

SQL Server est la base principale du backend. Le mobile ne se connecte jamais directement à une base ni au stockage des documents. L'API authentifie chaque requête, vérifie les droits, applique les règles métier et contrôle l'accès aux pièces.

## 3. Organisation du dépôt

```text
apps/
  frontend/
    src/
      app/                 # composition de l'application
      navigation/          # routes et gardes selon le rôle
      features/
        auth/              # inscription, connexion, session
        claims/            # création, détail, suivi d'un sinistre
        claim-assist/      # affichage des conseils et pièces manquantes
        profile/           # profil et véhicules
      components/          # composants UI réutilisables
      services/            # client HTTP, stockage local non sensible
      hooks/               # hooks transverses
      context/             # session et état global léger
      theme/               # couleurs, typographie, espacements
  backend/
    src/
      config/               # connexion et paramètres SQL Server
      database/             # initialisation du schéma SQL
      modules/
        auth/ users/ vehicles/
        claims/ documents/ claim-assist/ notifications/
          routes/ controller/ service/ repository
      shared/               # utilitaires transverses
    tests/                 # tests ajoutés avec les fonctionnalités
 docs/
```

Chaque module API suit autant que nécessaire le flux `routes → controller → service → repository`. Les routes définissent le contrat HTTP, les contrôleurs traduisent requête/réponse, les services portent les règles métier et les repositories isolent SQL Server. Éviter les contrôleurs contenant des règles métier.

Chaque feature mobile regroupe ses écrans, composants et logique propres. Les composants génériques restent dans `components/`; les écrans ne doivent pas contenir l'accès HTTP directement.

## 4. Modules métier

- **Auth** : inscription, connexion, renouvellement/révocation de session. Les mots de passe sont hachés avec bcrypt ; les jetons sont validés par l'API.
- **Users** : profil et rôle (`INSURED`, `MANAGER`). Le rôle envoyé par le client n'est jamais considéré comme fiable.
- **Vehicles** : véhicules associés à leur assuré.
- **Claims** : déclaration, consultation et transitions d'état autorisées.
- **Documents** : métadonnées, téléversement et accès privé aux fichiers. Les fichiers sont liés à un sinistre et à un type de pièce.
- **ClaimAssist** : règles de complétude, incohérences détectables et recommandations contextualisées.
- **Notifications** : événements destinés à informer l'assuré d'une demande de complément ou d'un changement d'état.

## 5. Parcours principal

1. L'assuré se connecte et choisit ou ajoute son véhicule.
2. Il crée une déclaration en plusieurs étapes et ajoute les pièces disponibles.
3. L'API enregistre la déclaration, puis ClaimAssist évalue les règles applicables.
4. Le dossier indique les pièces manquantes et les recommandations avec leurs raisons.
5. Le gestionnaire consulte les dossiers, vérifie les pièces et peut demander un complément ou effectuer une transition d'état autorisée.
6. Chaque changement est historisé. L'assuré voit la timeline et les prochaines actions.

## 6. Cycle de vie indicatif d'un dossier

```text
INCOMPLET → SOUMIS → EN_EXAMEN → VALIDE
                         │
                         ▼
                COMPLEMENT_DEMANDE
                         │ dossier complété
                         └──────────────→ SOUMIS
```

Ces valeurs suivent le diagramme UML. `INCOMPLET` indique qu'une information ou une pièce requise manque ; `SOUMIS` indique que l'assuré a envoyé les éléments requis. Les transitions sont validées côté serveur et ajoutent un événement d'historique (acteur, date, ancien état, nouvel état, commentaire). Le statut reste une seule étape du cycle de vie, comme dans l'UML.

## 7. ClaimAssist : règles explicables

Les règles sont des fonctions déterministes avec des entrées explicites (type de sinistre, date, réponses, documents présents) et des résultats structurés (code, niveau, message, action recommandée). Exemple : une déclaration nécessitant un constat sans document `CONSTAT_AMIABLE` produit une exigence manquante et recommande son ajout. Chaque recommandation doit être traçable à une règle identifiée. Les règles sont versionnées côté API ; le mobile ne fait qu'afficher le résultat.

L'assistant informe et contrôle la complétude. Il ne confirme ni la responsabilité, ni la couverture, ni le montant d'indemnisation. Toute décision de gestion reste validée par le gestionnaire.

## 8. Modèle de données initial

Le script `apps/backend/src/database/init-schema.sql` crée le schéma relationnel SQL Server et sépare la chronologie dans `ClaimEvents`. Il ajoute aussi les réponses au questionnaire et les éléments demandés pour chaque complément.

- `User` : nom, email normalisé et unique, hash du mot de passe non sélectionné par défaut, rôle et état du compte.
- `Vehicle` : propriétaire, immatriculation, marque/modèle et données utiles au contrat. L'immatriculation est unique par assuré.
- `Claim` : référence unique, assuré, véhicule, contrat éventuel, date/lieu/description et statut UML. Ses réponses au questionnaire sont dans `ClaimResponses` et sa chronologie dans `ClaimEvents`.
- `ClaimRequest` et `ClaimRequestItem` : demande du gestionnaire et liste des éléments à fournir.
- `Document` : sinistre, type (`PHOTO`, `CONSTAT_AMIABLE` ou `AUTRE_JUSTIFICATIF`), nom original, clé privée de stockage non sélectionnée par défaut, type MIME, taille et état de vérification.
- `Notification` : destinataire, sinistre éventuel, contenu, type et date de lecture.

`InsuranceContracts` est une extension métier absente du diagramme UML ; le lien depuis `Claim` est donc facultatif dans ce schéma. À confirmer avec l'enseignant si les contrats doivent faire partie du périmètre UML.

Pour initialiser ou mettre à jour le schéma, exécuter `apps/backend/src/database/init-schema.sql` dans SQL Server Management Studio (SSMS). Le script migre les anciens statuts connus vers les valeurs de l'UML et s'arrête explicitement si une donnée ne peut pas être convertie.

Les fichiers binaires ne sont pas stockés dans SQL Server ; seules leurs métadonnées et clés de stockage y figurent. Le stockage local de l'application ne conserve pas de jetons ou pièces sensibles sans protection adaptée.

## 9. Contrats REST de départ

Préfixe : `/api/v1`.

Les routes d'authentification implémentées à ce stade sont :

- `POST /auth/register` : crée un compte assuré et retourne un jeton Bearer.
- `POST /auth/login` : vérifie les identifiants et retourne un jeton Bearer.

Les autres routes prévues mais pas encore implémentées sont :

- `POST /auth/refresh`
- `GET /me`, `GET /vehicles`, `POST /vehicles`
- `POST /claims`, `GET /claims`, `GET /claims/:claimId`
- `POST /claims/:claimId/documents`, `DELETE /claims/:claimId/documents/:documentId`
- `GET /claims/:claimId/assist`
- `GET /manager/claims`, `PATCH /manager/claims/:claimId/status`, `POST /manager/claims/:claimId/requests`

Les routes gestionnaire exigent un rôle gestionnaire et une vérification côté serveur. Un assuré ne peut accéder qu'à ses propres dossiers. Les réponses d'erreur suivent un format commun et ne révèlent pas de détails internes.

## 10. Principes de sécurité et qualité

- Valider les entrées côté API et limiter taille/type des fichiers téléversés.
- Autoriser les types MIME nécessaires et vérifier les fichiers reçus ; utiliser des clés de stockage générées par le serveur.
- Protéger les pièces par contrôle d'accès, jamais par URL publique permanente.
- Ne jamais committer de secrets ; fournir une configuration par variables d'environnement et un exemple sans valeur réelle.
- Journaliser les événements métier utiles sans inscrire de mots de passe, jetons ou contenu sensible des documents.
- Garder les règles de transition et de propriété dans les services API.

## 11. Ordre de construction proposé

1. Initialiser les deux applications et la configuration commune.
2. Définir les contrats et le modèle utilisateur/session.
3. Construire le profil assuré et ses véhicules.
4. Construire la déclaration, le téléversement et ClaimAssist.
5. Construire la consultation gestionnaire et les transitions historisées.
6. Ajouter notifications, durcissement et validation des parcours.
