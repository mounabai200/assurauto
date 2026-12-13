const express = require('express');
const { getPool } = require('../config/database');

const router = express.Router();

router.get('/', (req, res) => {
  res.json({ status: 'ok' });
});

router.get('/db', async (req, res) => {
  try {
    const pool = await getPool();
    const result = await pool.request().query(
      'SELECT DB_NAME() AS databaseName, SYSUTCDATETIME() AS checkedAt'
    );

    res.json({
      status: 'ok',
      database: result.recordset[0].databaseName,
      checkedAt: result.recordset[0].checkedAt
    });
  } catch (error) {
    console.error('SQL Server health check failed:', error.message);
    res.status(503).json({
      status: 'error',
      database: 'unavailable'
    });
  }
});

module.exports = router;
