const authService = require('../services/auth.service');
const { AppError } = require('../middleware/errorHandler');

class AuthController {
  async register(req, res, next) {
    try {
      const { email, password, fullName, phoneNumber } = req.body;
      if (!email || !password || !fullName) {
        throw new AppError('Email, mot de passe et nom complet requis', 400, 'MISSING_FIELDS');
      }
      const result = await authService.registerUser({ email, password, fullName, phoneNumber });
      res.status(201).json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async login(req, res, next) {
    try {
      const { email, password } = req.body;
      if (!email || !password) {
        throw new AppError('Email et mot de passe requis', 400, 'MISSING_FIELDS');
      }
      const result = await authService.loginUser({ email, password });
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async adminLogin(req, res, next) {
    try {
      const { email, password } = req.body;
      if (!email || !password) {
        throw new AppError('Email et mot de passe requis', 400, 'MISSING_FIELDS');
      }
      const result = await authService.loginAdmin({ email, password });
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async getProfile(req, res, next) {
    try {
      const user = await authService.getUserProfile(req.user.uid, req.user.email);
      res.json({ success: true, data: user });
    } catch (error) { next(error); }
  }

  async logout(req, res) {
    res.json({ success: true, message: 'Déconnexion réussie' });
  }
}

module.exports = new AuthController();
