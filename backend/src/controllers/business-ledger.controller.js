const ledgerService = require('../services/business-ledger.service');

class BusinessLedgerController {
  async listCashboxes(req, res, next) {
    try {
      const cashboxes = await ledgerService.listCashboxes(req.user.uid, req.params.businessId);
      res.json({ success: true, data: { cashboxes } });
    } catch (error) { next(error); }
  }

  async createCashbox(req, res, next) {
    try {
      const cashbox = await ledgerService.createCashbox(req.user.uid, req.params.businessId, req.body);
      res.status(201).json({ success: true, data: { cashbox } });
    } catch (error) { next(error); }
  }

  async updateCashbox(req, res, next) {
    try {
      const cashbox = await ledgerService.updateCashbox(
        req.user.uid, req.params.businessId, req.params.cashboxId, req.body,
      );
      res.json({ success: true, data: { cashbox } });
    } catch (error) { next(error); }
  }

  async cashboxSummary(req, res, next) {
    try {
      const summary = await ledgerService.getCashboxSummary(
        req.user.uid,
        req.params.businessId,
        req.params.cashboxId,
        req.query,
      );
      res.json({ success: true, data: summary });
    } catch (error) { next(error); }
  }

  async listJournalEntries(req, res, next) {
    try {
      const result = await ledgerService.listJournalEntries(
        req.user.uid, req.params.businessId, req.query,
      );
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async cashComparison(req, res, next) {
    try {
      const { kind, currentPeriod, previousPeriod } = req.query;
      const result = await ledgerService.getCashComparison(
        req.user.uid, req.params.businessId, kind, currentPeriod, previousPeriod,
      );
      res.json({ success: true, data: result });
    } catch (error) { next(error); }
  }

  async createJournalEntry(req, res, next) {
    try {
      const entry = await ledgerService.createJournalEntry(
        req.user.uid,
        req.params.businessId,
        req.body,
        req.get('Idempotency-Key'),
      );
      res.status(entry.replayed ? 200 : 201).json({ success: true, data: { entry } });
    } catch (error) { next(error); }
  }
}

module.exports = new BusinessLedgerController();
