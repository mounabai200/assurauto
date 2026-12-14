const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

const PASSWORD_HASH_ROUNDS = 12;

class AuthError extends Error {
  constructor(statusCode, message) {
    super(message);
    this.name = 'AuthError';
    this.statusCode = statusCode;
  }
}

function assertObjectInput(input) {
  if (input === null || typeof input !== 'object' || Array.isArray(input)) {
    throw new AuthError(400, 'Le corps de la requête doit être un objet JSON.');
  }
}

function normalizeEmail(email) {
  if (typeof email !== 'string') {
    throw new AuthError(400, 'Saisissez une adresse e-mail valide.');
  }

  const normalizedEmail = email.trim().toLowerCase();
  if (
    normalizedEmail.length > 320 ||
    !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalizedEmail)
  ) {
    throw new AuthError(400, 'Saisissez une adresse e-mail valide.');
  }

  return normalizedEmail;
}

function validateNewPassword(password) {
  if (
    typeof password !== 'string' ||
    password.length < 8 ||
    Buffer.byteLength(password, 'utf8') > 72
  ) {
    throw new AuthError(
      400,
      'Le mot de passe doit contenir au moins 8 caractères et ne pas dépasser 72 octets.',
    );
  }
}

function validateLoginPassword(password) {
  if (
    typeof password !== 'string' ||
    password.length === 0 ||
    Buffer.byteLength(password, 'utf8') > 72
  ) {
    throw new AuthError(400, 'Saisissez un mot de passe valide.');
  }
}

function getJwtSecret() {
  const secret = process.env.JWT_SECRET;
  if (!secret || Buffer.byteLength(secret, 'utf8') < 32) {
    throw new Error('JWT_SECRET must contain at least 32 bytes.');
  }

  return secret;
}

function createSession(user, secret) {
  const token = jwt.sign(
    { role: user.role },
    secret,
    { subject: String(user.userId), expiresIn: '1h' },
  );

  return {
    token,
    tokenType: 'Bearer',
    expiresIn: 3600,
    user: {
      id: String(user.userId),
      fullName: user.fullName,
      email: user.email,
      role: user.role,
    },
  };
}

function createAuthService(repository) {
  async function register(input) {
    assertObjectInput(input);

    const fullName =
      typeof input.fullName === 'string' ? input.fullName.trim() : '';
    if (fullName.length === 0 || fullName.length > 120) {
      throw new AuthError(400, 'Le nom doit contenir entre 1 et 120 caractères.');
    }

    const emailNormalized = normalizeEmail(input.email);
    const password = input.password;
    validateNewPassword(password);
    const secret = getJwtSecret();

    if (await repository.findUserByEmail(emailNormalized)) {
      throw new AuthError(409, 'Cette adresse e-mail est déjà utilisée.');
    }

    const passwordHash = await bcrypt.hash(password, PASSWORD_HASH_ROUNDS);
    let user;
    try {
      user = await repository.createUser({
        fullName,
        email: input.email.trim(),
        emailNormalized,
        passwordHash,
      });
    } catch (error) {
      if (error.number === 2601 || error.number === 2627) {
        throw new AuthError(409, 'Cette adresse e-mail est déjà utilisée.');
      }
      throw error;
    }

    return createSession(user, secret);
  }

  async function login(input) {
    assertObjectInput(input);

    const emailNormalized = normalizeEmail(input.email);
    validateLoginPassword(input.password);
    const secret = getJwtSecret();

    const user = await repository.findUserByEmail(emailNormalized);
    if (
      !user ||
      !user.isActive ||
      !(await bcrypt.compare(input.password, user.passwordHash))
    ) {
      throw new AuthError(401, 'Adresse e-mail ou mot de passe incorrect.');
    }

    return createSession(user, secret);
  }

  return { login, register };
}

module.exports = { AuthError, createAuthService };
