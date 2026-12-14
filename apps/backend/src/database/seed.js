// Donnees de test pour le developpement local UNIQUEMENT.
const path = require('node:path');

// Charger .env AVANT database.js : il lit la config des qu'il est importe.
require('dotenv').config({ path: path.resolve(__dirname, '..', '..', '.env') });

const bcrypt = require('bcryptjs');
const { getPool, closePool, sql } = require('../config/database');

if (process.env.NODE_ENV === 'production') {
  console.error('db:seed est interdit en production.');
  process.exit(1);
}

// Mot de passe connu de toute l'equipe : comptes de test locaux seulement.
const PASSWORD = 'Test1234!';

// Emails deja en minuscules : ils servent aussi de EmailNormalized.
// Le domaine .test est reserve, il ne peut appartenir a personne.
const USERS = [
  { fullName: 'Gestionnaire Test', email: 'gestionnaire@assurauto.test', role: 'MANAGER' },
  { fullName: 'Assure Test', email: 'assure@assurauto.test', role: 'INSURED' },
];

async function main() {
  const pool = await getPool();
  const passwordHash = await bcrypt.hash(PASSWORD, 12);

  for (const user of USERS) {
    const result = await pool
      .request()
      .input('fullName', sql.NVarChar(120), user.fullName)
      .input('email', sql.NVarChar(320), user.email)
      .input('passwordHash', sql.NVarChar(255), passwordHash)
      .input('role', sql.NVarChar(20), user.role)
      .query(`
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE EmailNormalized = @email)
        BEGIN
          INSERT INTO dbo.Users (FullName, Email, EmailNormalized, PasswordHash, Role)
          VALUES (@fullName, @email, @email, @passwordHash, @role);
        END
      `);

    const created = result.rowsAffected.some((count) => count > 0);
    console.log(`${created ? 'cree  ' : 'existe'}  ${user.role.padEnd(7)}  ${user.email}`);
  }
}

main()
  .catch((error) => {
    console.error('Seed echoue :', error.message);
    process.exitCode = 1;
  })
  .finally(() => closePool());