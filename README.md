# AssurAuto

Application mobile de déclaration et de suivi des sinistres automobiles, avec ClaimAssist pour guider l'assuré et contrôler la complétude du dossier.

## Architecture

Monorepo JavaScript (npm workspaces) :

- `apps/frontend` : application Expo / React Native pour les assurés et gestionnaires.
- `apps/backend` : API Node.js (Express) et accès à SQL Server.
- `docs/architecture.md` : responsabilités, flux métier et règles de conception.

## Prérequis (Windows)

- **Node.js 22** ou plus récent, et **Git**.
- **SQL Server 2022 Express**, instance `SQLEXPRESS`, authentification Windows.
- **ODBC Driver 18 for SQL Server** : SQL Server installe la version 17, mais le projet utilise la 18.
  `winget install Microsoft.msodbcsql.18`
- **sqlcmd** : `winget install sqlcmd`
- Optionnel : **Expo Go** sur votre téléphone.

> Après une installation avec winget, **fermez complètement VS Code (ou le terminal) et rouvrez-le**. Sinon, la commande ne sera pas trouvée.

## Démarrage

Toutes les commandes se lancent depuis la **racine** du dépôt.

1. Installer les dépendances (une seule fois pour tout le projet) :
   ```
   npm install
   ```
2. Créer les fichiers d'environnement :
   ```
   Copy-Item apps/backend/.env.example apps/backend/.env
   Copy-Item apps/frontend/.env.example apps/frontend/.env
   ```
   Dans `apps/backend/.env`, remplacez `JWT_SECRET` par une valeur générée avec :
   ```
   node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"
   ```
   Ne partagez et ne commitez jamais vos fichiers `.env`.
3. Créer la base et les comptes de test :
   ```
   npm run db:init
   npm run db:seed
   ```
   Les deux commandes peuvent être relancées sans risque.
4. Lancer l'API et l'application :
   ```
   npm run dev
   ```
   API : http://localhost:3000/api/v1/health/db doit répondre `"status": "ok"`. Application web : http://localhost:8081.

   Pour voir le QR code et utiliser les raccourcis d'Expo, lancez plutôt les deux parties dans deux terminaux : `npm run dev:api` et `npm run dev:app`.

## Comptes de test

Créés par `npm run db:seed`, **pour le développement local uniquement** :

| Rôle | Email | Mot de passe |
|---|---|---|
| Gestionnaire | `gestionnaire@assurauto.test` | `Test1234!` |
| Assuré | `assure@assurauto.test` | `Test1234!` |

## Tester sur un téléphone

1. Le PC et le téléphone doivent être sur le **même Wi-Fi**.
2. Trouvez l'adresse IPv4 du PC (`ipconfig`, carte Wi-Fi) et mettez-la dans `apps/frontend/.env` :
   `EXPO_PUBLIC_API_URL=http://VOTRE_IP:3000/api/v1`
3. Autorisez **Node.js** sur les réseaux **privés** dans le pare-feu Windows, et vérifiez que votre Wi-Fi est en réseau privé.
4. Vérifiez depuis le navigateur du téléphone : `http://VOTRE_IP:3000/api/v1/health`.
5. **Téléphone** : connectez-vous au même compte Expo dans Expo Go et sur le PC (`cd apps/frontend`, puis `npx expo login`).
6. Relancez Expo en vidant le cache (les variables `EXPO_PUBLIC_` sont lues au démarrage) :
   `npm start -w apps/frontend -- --clear`, puis scannez le QR code.

## Scripts

| Commande | Rôle |
|---|---|
| `npm run dev` | API + application dans un seul terminal |
| `npm run dev:api` / `npm run dev:app` | Chaque partie séparément |
| `npm run db:init` | Crée la base `AssurAuto` et ses tables |
| `npm run db:seed` | Crée les comptes de test |
| `npm test` | Lance les tests de tous les workspaces |

## Dépannage

- **`git`, `sqlcmd` ou `node` n'est pas reconnu** : redémarrez complètement VS Code ou le terminal après l'installation.
- **`Data source name not found and no default driver specified`** : ODBC Driver 18 n'est pas installé.
- **`sqlcmd` reste bloqué en local** : le préfixe `lpc:` (déjà dans `db:init`) force une connexion locale.
- **Après une mise à jour de `msnodesqlv8`** : modifiez sa version dans `allowScripts` du `package.json` racine, puis lancez `npm rebuild msnodesqlv8`.
- **Après un `git pull`** : comparez vos `.env` avec les `.env.example`. Une nouvelle variable a peut-être été ajoutée.

## Organisation du code

- `apps/backend/src/config` : connexion et paramètres SQL Server.
- `apps/backend/src/database` : schéma SQL (`init-schema.sql`) et données de test (`seed.js`).
- `apps/backend/src/modules` : une fonctionnalité par dossier, selon le flux `routes → controller → service → repository`. Seul `auth` existe aujourd'hui ; créez les autres modules quand vous développez la fonctionnalité.
- `apps/frontend/src` : `navigation`, `screens` et `services` de l'application.

Le détail est dans [docs/architecture.md](docs/architecture.md).