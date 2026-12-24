const obligationsService = require('../services/business-obligations.service');

class BusinessObligationsController {
  async list(req, res, next) {
    try {
      const result = await obligationsService.list(req.user.uid, req.params.businessId, req.params.kind, req.query);
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async create(req, res, next) {
    try {
      const document = await obligationsService.create(
        req.user.uid, req.params.businessId, req.params.kind, req.body, req.get('Idempotency-Key'),
      );
      res.status(document.replayed ? 200 : 201).json({ success: true, data: { document } });
    } catch (error) { next(error); }
  }

  async get(req, res, next) {
    try {
      const result = await obligationsService.get(
        req.user.uid, req.params.businessId, req.params.kind, req.params.documentId, req.query,
      );
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async settle(req, res, next) {
    try {
      const result = await obligationsService.settle(
        req.user.uid,
        req.params.businessId,
        req.params.kind,
        req.params.documentId,
        req.body,
        req.get('Idempotency-Key'),
      );
      res.status(result.replayed ? 200 : 201).json({ success: true, data: result });
    } catch (error) { next(error); }
  }
}

module.exports = new BusinessObligationsController();
