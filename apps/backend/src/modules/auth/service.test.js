const assert = require('node:assert/strict');
const test = require('node:test');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { AuthError, createAuthService } = require('./service');

const TEST_SECRET = 'test-secret-for-assurauto-auth-tests-32-bytes';

function createFakeRepository() {
  const usersByEmail = new Map();
  let nextUserId = 1;

  return {
    usersByEmail,
    async findUserByEmail(emailNormalized) {
      return usersByEmail.get(emailNormalized) || null;
    },
    async createUser(userDetails) {
      const user = {
        ...userDetails,
        userId: nextUserId++,
        role: 'INSURED',
        isActive: true,
      };
      usersByEmail.set(user.emailNormalized, user);
      return user;
    },
  };
}

test('registration stores a hash and login returns a signed session', async (t) => {
  const previousSecret = process.env.JWT_SECRET;
  process.env.JWT_SECRET = TEST_SECRET;
  t.after(() => {
    if (previousSecret === undefined) {
      delete process.env.JWT_SECRET;
    } else {
      process.env.JWT_SECRET = previousSecret;
    }
  });

  const repository = createFakeRepository();
  const service = createAuthService(repository);

  const registration = await service.register({
    fullName: '  Nadia Exemple ',
    email: 'NADIA@EXAMPLE.COM ',
    password: 'motdepasse-securise',
    role: 'MANAGER',
  });

  const storedUser = repository.usersByEmail.get('nadia@example.com');
  assert.equal(storedUser.fullName, 'Nadia Exemple');
  assert.equal(storedUser.email, 'NADIA@EXAMPLE.COM');
  assert.equal(storedUser.role, 'INSURED');
  assert.notEqual(storedUser.passwordHash, 'motdepasse-securise');
  assert.equal(
    await bcrypt.compare('motdepasse-securise', storedUser.passwordHash),
    true,
  );
  assert.equal(Object.hasOwn(registration.user, 'passwordHash'), false);
  assert.equal(jwt.verify(registration.token, TEST_SECRET).sub, '1');

  const login = await service.login({
    email: 'nadia@example.com',
    password: 'motdepasse-securise',
  });
  assert.equal(login.user.email, 'NADIA@EXAMPLE.COM');

  await assert.rejects(
    () =>
      service.login({
        email: 'nadia@example.com',
        password: 'mauvais-mot-de-passe',
      }),
    (error) => error instanceof AuthError && error.statusCode === 401,
  );
  await assert.rejects(
    () =>
      service.register({
        fullName: 'Nadia Exemple',
        email: 'nadia@example.com',
        password: 'motdepasse-securise',
      }),
    (error) => error instanceof AuthError && error.statusCode === 409,
  );
});

test('registration rejects invalid fields before accessing the repository', async () => {
  const service = createAuthService(createFakeRepository());

  await assert.rejects(
    () =>
      service.register({
        fullName: '',
        email: 'not-an-email',
        password: 'short',
      }),
    (error) => error instanceof AuthError && error.statusCode === 400,
  );
});

test('registration requires JWT_SECRET before accessing the repository', async (t) => {
  const previousSecret = process.env.JWT_SECRET;
  delete process.env.JWT_SECRET;
  t.after(() => {
    if (previousSecret !== undefined) {
      process.env.JWT_SECRET = previousSecret;
    }
  });

  let repositoryAccessed = false;
  const service = createAuthService({
    async findUserByEmail() {
      repositoryAccessed = true;
      return null;
    },
    async createUser() {
      repositoryAccessed = true;
      throw new Error('This should not be called.');
    },
  });

  await assert.rejects(
    () =>
      service.register({
        fullName: 'Nadia Exemple',
        email: 'nadia@example.com',
        password: 'motdepasse-securise',
      }),
    /JWT_SECRET must contain at least 32 bytes/,
  );
  assert.equal(repositoryAccessed, false);
});
