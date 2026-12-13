const path = require('node:path');

require('dotenv').config({ path: path.resolve(__dirname, '..', '.env') });

const app = require('./app');
const { closePool } = require('./config/database');

const port = Number(process.env.PORT || 3000);

if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error('PORT must be an integer between 1 and 65535.');
}

const server = app.listen(port, () => {
  console.log(`AssurAuto API listening on http://localhost:${port}`);
});

let isShuttingDown = false;

async function shutdown(signal) {
  if (isShuttingDown) {
    return;
  }
  isShuttingDown = true;
  console.log(`${signal} received; shutting down.`);

  server.close(async (error) => {
    if (error) {
      console.error('Failed to close HTTP server:', error.message);
      process.exitCode = 1;
    }

    try {
      await closePool();
    } catch (poolError) {
      console.error('Failed to close SQL Server connection:', poolError.message);
      process.exitCode = 1;
    }
  });
}

process.on('SIGINT', () => void shutdown('SIGINT'));
process.on('SIGTERM', () => void shutdown('SIGTERM'));
