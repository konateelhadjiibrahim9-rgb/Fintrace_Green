const businessService = require('../services/business.service');

class BusinessesController {
  async listMine(req, res, next) {
    try { res.json({ success: true, data: { businesses: await businessService.listForUser(req.user.uid) } }); }
    catch (error) { next(error); }
  }
  async create(req, res, next) {
    try { res.status(201).json({ success: true, data: await businessService.createBusiness(req.user.uid, req.body) }); }
    catch (error) { next(error); }
  }
  async get(req, res, next) {
    try { res.json({ success: true, data: await businessService.getBusiness(req.user.uid, req.params.businessId) }); }
    catch (error) { next(error); }
  }
  async listMembers(req, res, next) {
    try { res.json({ success: true, data: { members: await businessService.listMembers(req.user.uid, req.params.businessId) } }); }
    catch (error) { next(error); }
  }
  async addMember(req, res, next) {
    try { res.status(201).json({ success: true, data: await businessService.addMember(req.user.uid, req.params.businessId, req.body) }); }
    catch (error) { next(error); }
  }
  async updateMember(req, res, next) {
    try { res.json({ success: true, data: await businessService.updateMemberRole(req.user.uid, req.params.businessId, req.params.memberUid, req.body) }); }
    catch (error) { next(error); }
  }
  async removeMember(req, res, next) {
    try { res.json({ success: true, data: await businessService.removeMember(req.user.uid, req.params.businessId, req.params.memberUid) }); }
    catch (error) { next(error); }
  }
  async listAllForAdmin(req, res, next) {
    try { res.json({ success: true, data: await businessService.listAllForAdmin(req.query) }); }
    catch (error) { next(error); }
  }
}

module.exports = new BusinessesController();
