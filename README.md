# AssurAuto

Application mobile de déclaration et de suivi des sinistres automobiles, avec ClaimAssist pour guider l'assuré et contrôler la complétude du dossier.

## Architecture initiale

Le dépôt est organisé en monorepo JavaScript :

- `apps/frontend` : application Expo / React Native pour les assurés et gestionnaires.
- `apps/backend` : backend Node.js et accès à SQL Server.
- `docs/architecture.md` : responsabilités, flux métier et règles de conception.

L'architecture détaillée est dans [docs/architecture.md](docs/architecture.md). Le backend Express fournit une première API exécutable avec des routes de santé et une vérification de connexion SQL Server. Le frontend contient maintenant un squelette Expo en JavaScript ; les écrans métier restent à développer.

## SQL Server

SQL Server est la base principale du backend. Le schéma initial se trouve dans `apps/backend/src/database/init-schema.sql`.

Pour créer la base sur une instance SQL Server, ouvrez ce fichier dans SQL Server Management Studio (SSMS) et exécutez-le avec un compte autorisé à créer une base. Il crée `AssurAuto` si elle n'existe pas, puis les tables et index sans ajouter de données fictives. Son exécution peut être répétée sans recréer les objets déjà présents.

Le script crée les tables `Users`, `Vehicles`, `InsuranceContracts`, `Claims`, `ClaimEvents`, `ClaimRequests`, `ClaimRequestItems`, `ClaimResponses`, `Documents` et `Notifications`, avec leurs relations et index. Il reprend les statuts du diagramme UML et ajoute une migration des anciens statuts du schéma initial.

## Backend

Depuis `apps/backend`, installez les dépendances avec `npm install`. Copiez `.env.example` vers `.env`, puis adaptez les paramètres de connexion. En local, l'authentification Windows est configurée par défaut ; elle nécessite le pilote ODBC SQL Server indiqué dans `.env`. Démarrez l'API avec `npm run dev`, puis vérifiez `http://localhost:3000/api/v1/health/db`. Une réponse `status: "ok"` confirme la connexion à SQL Server.

Les premières routes d'authentification sont disponibles : `POST /api/v1/auth/register` et `POST /api/v1/auth/login`. Ajoutez une valeur secrète de 32 octets minimum dans `JWT_SECRET` de votre fichier `.env` avant de les utiliser. Vous pouvez en générer une avec `node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"`. Ne partagez pas cette valeur et ne la commitez jamais. Les mots de passe sont hachés avant d'être stockés. Lancez les tests avec `npm test`.

## Application mobile

Depuis `apps/frontend`, installez les dépendances avec `npm install`, puis lancez Expo avec `npm start`. Le projet utilise le modèle JavaScript vierge d'Expo ; React Navigation et AsyncStorage sont installés pour les prochaines fonctionnalités, mais les écrans et la navigation métier restent à construire.

Depuis l'écran d'accueil, le bouton « Tester la connexion à la base » vérifie le backend et SQL Server via `GET /api/v1/health/db`. Pour le Web local, l'URL par défaut est `http://localhost:3000/api/v1`. Le backend autorise par défaut l'origine Expo Web `http://localhost:8081`.

Le formulaire « Créer un compte » utilise `POST /api/v1/auth/register`. La connexion et la conservation d'une session seront ajoutées dans une étape suivante ; définissez d'abord `JWT_SECRET` dans le `.env` du backend.

## Organisation du code

- `apps/backend/src/config` : connexion et paramètres SQL Server.
- `apps/backend/src/database` : script d'initialisation du schéma SQL.
- `apps/backend/src/modules` : fonctionnalités backend, une par dossier (`auth`, `users`, `vehicles`, `claims`, `documents`, `claim-assist`, `notifications`).
- `apps/frontend/src` : structure React Native, séparée du backend.
- `docs/architecture.md` : parcours métier et conventions d'organisation.

Dans chaque module backend, ajouter les fichiers au besoin selon le flux `routes → controller → service → repository`. Les dossiers sont préparés sans fichiers vides pour les fonctionnalités qui ne sont pas encore développées.
