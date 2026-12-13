const API_BASE_URL =
  (process.env.EXPO_PUBLIC_API_URL || 'http://localhost:3000/api/v1').replace(
    /\/+$/,
    '',
  );

async function request(path, options = {}) {
  let response;
  try {
    response = await fetch(`${API_BASE_URL}${path}`, options);
  } catch {
    throw new Error('API inaccessible. Vérifie son adresse et son démarrage.');
  }

  let result;
  try {
    result = await response.json();
  } catch {
    throw new Error('Le backend a renvoyé une réponse invalide.');
  }

  if (response.status === 503) {
    throw new Error('API joignable, mais SQL Server ne répond pas.');
  }
  if (!response.ok) {
    throw new Error(
      result.error || `Le backend a répondu avec le code HTTP ${response.status}.`,
    );
  }

  return result;
}

export async function checkDatabaseHealth() {
  const result = await request('/health/db');
  if (result.status !== 'ok' || typeof result.database !== 'string') {
    throw new Error('La réponse du backend ne confirme pas la connexion SQL.');
  }

  return result;
}

export async function registerUser({ fullName, email, password }) {
  const session = await request('/auth/register', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ fullName, email, password }),
  });

  if (
    typeof session.token !== 'string' ||
    !session.user ||
    typeof session.user.email !== 'string'
  ) {
    throw new Error('Le backend a renvoyé une réponse d’inscription invalide.');
  }

  return session;
}
