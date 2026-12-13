const express = require('express');
const cors = require('cors');
const authRoutes = require('./modules/auth/routes');
const healthRoutes = require('./routes/health');

const app = express();

app.disable('x-powered-by');
app.use(
  cors({
    origin: process.env.FRONTEND_ORIGIN || 'http://localhost:8081',
  }),
);
app.use(express.json({ limit: '1mb' }));
app.use('/api/v1/auth', authRoutes);
app.use('/api/v1/health', healthRoutes);

app.use((req, res) => {
  res.status(404).json({ error: 'Route not found' });
});

app.use((error, req, res, next) => {
  if (error.type === 'entity.parse.failed') {
    return res.status(400).json({ error: 'Le corps JSON est invalide.' });
  }

  console.error('Unhandled API request error:', error.message);
  return res.status(500).json({ error: 'Une erreur interne est survenue.' });
});

module.exports = app;
