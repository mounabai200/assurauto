function createDatabaseClient() {
  const auth = (process.env.SQLSERVER_AUTH || 'windows').toLowerCase();
  const host = process.env.SQLSERVER_HOST;
  const database = process.env.SQLSERVER_DATABASE || 'AssurAuto';
  const instance = process.env.SQLSERVER_INSTANCE;

  if (!host) {
    throw new Error('SQLSERVER_HOST must be set.');
  }

  const pool = {
    max: 10,
    min: 0,
    idleTimeoutMillis: 30000
  };

  const connectionOptions = {
    trustServerCertificate: true
  };

  if (auth === 'windows') {
    const sql = require('mssql/msnodesqlv8');
    const server = instance ? `${host}\\${instance}` : host;

    return {
      sql,
      config: {
        server,
        database,
        driver: process.env.SQLSERVER_ODBC_DRIVER || 'ODBC Driver 18 for SQL Server',
        pool,
        connectionTimeout: 15000,
        requestTimeout: 15000,
        options: {
          ...connectionOptions,
          trustedConnection: true
        }
      }
    };
  }

  if (auth === 'sql') {
    const user = process.env.SQLSERVER_USER;
    const password = process.env.SQLSERVER_PASSWORD;

    if (!user || !password) {
      throw new Error('SQLSERVER_USER and SQLSERVER_PASSWORD must be set for SQL authentication.');
    }

    const sql = require('mssql');

    return {
      sql,
      config: {
        user,
        password,
        server: host,
        database,
        pool,
        connectionTimeout: 15000,
        requestTimeout: 15000,
        options: {
          ...connectionOptions,
          encrypt: true,
          ...(instance ? { instanceName: instance } : {})
        }
      }
    };
  }

  throw new Error('SQLSERVER_AUTH must be either "windows" or "sql".');
}

const { sql, config } = createDatabaseClient();
let poolPromise;

function getPool() {
  if (!poolPromise) {
    poolPromise = new sql.ConnectionPool(config).connect().catch((error) => {
      poolPromise = undefined;
      throw error;
    });
  }

  return poolPromise;
}

async function closePool() {
  if (!poolPromise) {
    return;
  }

  const pool = await poolPromise;
  poolPromise = undefined;
  await pool.close();
}

module.exports = { getPool, closePool, sql };
