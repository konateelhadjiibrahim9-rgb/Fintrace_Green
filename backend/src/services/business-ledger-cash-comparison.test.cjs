const test = require('node:test');
const assert = require('node:assert/strict');

class AppError extends Error {
  constructor(message, statusCode, code) { super(message); this.statusCode = statusCode; this.code = code; }
}
const configPath = require.resolve('../config/firebase');
const errorPath = require.resolve('../middleware/errorHandler');
const businessPath = require.resolve('./business.service');
require.cache[configPath] = { id: configPath, filename: configPath, loaded: true, exports: { getDb: () => null } };
require.cache[errorPath] = { id: errorPath, filename: errorPath, loaded: true, exports: { AppError } };
require.cache[businessPath] = { id: businessPath, filename: businessPath, loaded: true, exports: {} };
const { BusinessLedgerService } = require('./business-ledger.service');

class Snapshot {
  constructor(id, value, path) { this.id = id; this.value = value; this.path = path; this.exists = value !== undefined; }
  data() { return this.value; }
}
class Ref {
  constructor(db, path) { this.db = db; this.path = path; this.id = path.split('/').at(-1); }
  collection(name) { return new Collection(this.db, `${this.path}/${name}`); }
  async get() { return new Snapshot(this.id, this.db.records.get(this.path)); }
}
class Query {
  constructor(db, path, max = Infinity, afterPath = null) { Object.assign(this, { db, path, max, afterPath }); }
  orderBy() { return this; }
  limit(max) { return new Query(this.db, this.path, max, this.afterPath); }
  startAfter(snapshot) { return new Query(this.db, this.path, this.max, snapshot.path); }
  async get() {
    const prefix = `${this.path}/`;
    const docs = [...this.db.records.entries()]
      .filter(([path]) => path.startsWith(prefix) && !path.slice(prefix.length).includes('/'))
      .map(([path, value]) => new Snapshot(path.split('/').at(-1), value, path));
    const afterIndex = this.afterPath ? docs.findIndex((doc) => doc.path === this.afterPath) + 1 : 0;
    return { docs: docs.slice(afterIndex, afterIndex + this.max) };
  }
}
class Collection extends Query {
  doc(id) { return new Ref(this.db, `${this.path}/${id}`); }
}
class FakeDb {
  records = new Map();
  collection(name) { return new Collection(this, name); }
  async runTransaction(callback) { return callback({ get: (query) => query.get() }); }
}

function fixture(clock = new Date('2027-01-15T12:00:00.000Z')) {
  const db = new FakeDb();
  db.records.set('businesses/shop/cashboxes/cash-a', {
    openingBalance: 100, currentBalance: 110, currency: 'XOF', createdAt: new Date('2026-10-15T08:00:00.000Z'),
  });
  db.records.set('businesses/shop/journalEntries/nov-income', {
    entryType: 'income', cashboxId: 'cash-a', amount: 20, currency: 'XOF', createdAt: new Date('2026-11-10T12:00:00.000Z'), date: new Date('2026-11-10T12:00:00.000Z'),
  });
  db.records.set('businesses/shop/journalEntries/dec-expense', {
    entryType: 'expense', cashboxId: 'cash-a', amount: 10, currency: 'XOF', createdAt: new Date('2026-12-10T12:00:00.000Z'), date: new Date('2026-12-10T12:00:00.000Z'),
  });
  const service = new BusinessLedgerService({
    dbProvider: () => db,
    authorize: async (uid, businessId, permission) => {
      if (uid !== 'viewer' || businessId !== 'shop' || permission !== 'read') {
        throw new AppError('Denied', 403, 'BUSINESS_ACCESS_DENIED');
      }
    },
    clock: () => clock,
  });
  return service;
}

test('compares periods using every persisted journal entry and keeps transfers explicit', async () => {
  const result = await fixture().getCashComparison('viewer', 'shop', 'monthly', '2026-12', '2026-11');
  assert.equal(result.complete, true);
  assert.deepEqual(result.changes, {
    opening: 20, income: -20, expense: 10, transfersIn: 0, transfersOut: 0, closing: -10,
  });
});

test('returns incomplete for future periods and rejects unauthorized or malformed reads', async () => {
  const service = fixture();
  assert.equal((await service.getCashComparison('viewer', 'shop', 'monthly', '2027-02', '2027-01')).complete, false);
  await assert.rejects(service.getCashComparison('outsider', 'shop', 'monthly', '2026-12', '2026-11'), {
    code: 'BUSINESS_ACCESS_DENIED', statusCode: 403,
  });
  await assert.rejects(service.getCashComparison('viewer', 'shop', 'quarterly', '2026-Q4', '2026-Q3'), {
    code: 'INVALID_REPORT_PERIOD', statusCode: 400,
  });
});

test('reads beyond one Firestore page and reconciles only an exact current closing date', async () => {
  const service = fixture(new Date('2027-01-31T12:00:00.000Z'));
  const db = service.dbProvider();
  for (let index = 0; index < 501; index += 1) {
    const id = `nov-${String(index).padStart(3, '0')}`;
    db.records.set(`businesses/shop/journalEntries/${id}`, {
      entryType: 'income', cashboxId: 'cash-a', amount: 1, currency: 'XOF',
      createdAt: new Date(Date.UTC(2026, 10, 10, 12, 0, index)),
      date: new Date('2026-11-10T12:00:00.000Z'),
    });
  }
  db.records.get('businesses/shop/cashboxes/cash-a').currentBalance = 611;
  const result = await service.getCashComparison('viewer', 'shop', 'monthly', '2027-01', '2026-12');
  assert.equal(result.complete, true);
  assert.equal(result.current.totals.opening, 611);
  assert.equal(result.current.reconciliation.status, 'balanced');
});

test('returns a functional data error for corrupt persisted entries', async () => {
  const service = fixture();
  const db = service.dbProvider();
  db.records.set('businesses/shop/journalEntries/corrupt', {
    entryType: 'income', cashboxId: 'cash-a', amount: 1.5, currency: 'XOF',
    createdAt: new Date('2026-12-01T00:00:00.000Z'), date: new Date('2026-12-01T00:00:00.000Z'),
  });
  await assert.rejects(service.getCashComparison('viewer', 'shop', 'monthly', '2026-12', '2026-11'), {
    code: 'INVALID_JOURNAL_DATA', statusCode: 422,
  });
});
