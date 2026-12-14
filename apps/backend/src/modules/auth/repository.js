const { getPool, sql } = require('../../config/database');

async function findUserByEmail(emailNormalized) {
  const pool = await getPool();
  const result = await pool
    .request()
    .input('emailNormalized', sql.NVarChar(320), emailNormalized)
    .query(`
      SELECT TOP (1)
        UserId AS userId,
        FullName AS fullName,
        Email AS email,
        EmailNormalized AS emailNormalized,
        PasswordHash AS passwordHash,
        Role AS role,
        IsActive AS isActive
      FROM dbo.Users
      WHERE EmailNormalized = @emailNormalized
    `);

  return result.recordset[0] || null;
}

async function createUser({ fullName, email, emailNormalized, passwordHash }) {
  const pool = await getPool();
  const result = await pool
    .request()
    .input('fullName', sql.NVarChar(120), fullName)
    .input('email', sql.NVarChar(320), email)
    .input('emailNormalized', sql.NVarChar(320), emailNormalized)
    .input('passwordHash', sql.NVarChar(255), passwordHash)
    .query(`
      INSERT INTO dbo.Users (FullName, Email, EmailNormalized, PasswordHash, Role)
      OUTPUT
        INSERTED.UserId AS userId,
        INSERTED.FullName AS fullName,
        INSERTED.Email AS email,
        INSERTED.Role AS role,
        INSERTED.IsActive AS isActive
      VALUES (@fullName, @email, @emailNormalized, @passwordHash, N'INSURED')
    `);

  return result.recordset[0];
}

module.exports = { createUser, findUserByEmail };
