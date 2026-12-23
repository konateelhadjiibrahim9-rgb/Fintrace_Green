const userService = require('../services/user.service');
const fcmService = require('../services/fcm.service');

class UsersController {
  async create(req, res, next) {
    try {
      const user = await userService.createUser(req.body, {
        allowPrivilegeChanges: req.user?.isSuperAdmin === true,
      });
      res.status(201).json({ success: true, data: user });
    } catch (error) { next(error); }
  }

  async getAll(req, res, next) {
    try {
      const result = await userService.getAllUsers(req.query);
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async getById(req, res, next) {
    try {
      const user = await userService.getUserById(req.params.id);
      res.json({ success: true, data: user });
    } catch (error) { next(error); }
  }

  async update(req, res, next) {
    try {
      const user = await userService.updateUser(req.params.id, req.body, {
        allowPrivilegeChanges: req.user?.isSuperAdmin === true,
        actor: req.user,
      });
      res.json({ success: true, data: user });
    } catch (error) { next(error); }
  }

  async remove(req, res, next) {
    try {
      const result = await userService.deleteUser(req.params.id, { actor: req.user });
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async getActivity(req, res, next) {
    try {
      const logs = await userService.getUserActivity(req.params.id, req.query);
      res.json({ success: true, data: logs });
    } catch (error) { next(error); }
  }

  async updateFCMToken(req, res, next) {
    try {
      // SÉCURITÉ: Utiliser l'UID de l'utilisateur authentifié, pas celui envoyé dans le body
      const userId = req.user?.uid;
      
      if (!userId) {
        return res.status(401).json({ 
          success: false, 
          error: 'Utilisateur non authentifié' 
        });
      }

      const { fcmToken } = req.body;

      if (!fcmToken) {
        return res.status(400).json({ 
          success: false, 
          error: 'FCM token requis' 
        });
      }

      // Mettre à jour le FCM token via le service FCM
      const success = await fcmService.updateFCMToken(userId, fcmToken);

      if (success) {
        res.json({ 
          success: true, 
          message: 'FCM token mis à jour avec succès' 
        });
      } else {
        res.status(500).json({ 
          success: false, 
          error: 'Erreur lors de la mise à jour du FCM token' 
        });
      }
    } catch (error) {
      console.error('ERREUR SUR /api/users/fcm-token:', error);
      console.error('Stack trace:', error.stack);
      console.error('req.user:', req.user);
      console.error('req.body:', req.body);
      next(error);
    }
  }
}

module.exports = new UsersController();
