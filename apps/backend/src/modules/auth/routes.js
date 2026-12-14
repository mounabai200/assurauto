const express = require('express');
const repository = require('./repository');
const { AuthError, createAuthService } = require('./service');

const router = express.Router();
const authService = createAuthService(repository);

function handleAuthRequest(action, successStatus = 200) {
  return async (req, res, next) => {
    try {
      const session = await action(req.body);
      return res.status(successStatus).json(session);
    } catch (error) {
      if (error instanceof AuthError) {
        return res.status(error.statusCode).json({ error: error.message });
      }
      return next(error);
    }
  };
}

router.post('/register', handleAuthRequest(authService.register, 201));
router.post('/login', handleAuthRequest(authService.login));

module.exports = router;
