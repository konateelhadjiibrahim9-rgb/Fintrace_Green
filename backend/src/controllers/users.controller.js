const userService = require('../services/user.service');

class UsersController {
  async create(req, res, next) {
    try {
      const user = await userService.createUser(req.body);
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
      const user = await userService.updateUser(req.params.id, req.body);
      res.json({ success: true, data: user });
    } catch (error) { next(error); }
  }

  async remove(req, res, next) {
    try {
      const result = await userService.deleteUser(req.params.id);
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async getActivity(req, res, next) {
    try {
      const logs = await userService.getUserActivity(req.params.id, req.query);
      res.json({ success: true, data: logs });
    } catch (error) { next(error); }
  }
}

module.exports = new UsersController();
