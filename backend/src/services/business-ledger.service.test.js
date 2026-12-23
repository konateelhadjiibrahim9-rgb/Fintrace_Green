const { AppError } = require('../middleware/errorHandler');
const { assertBusinessPermission } = require('./business.policy');
const { BusinessLedgerService } = require('./business-ledger.service');

class Snapshot {
  constructor(id, value) { this.id = id; this.value = value; this.exists = value !== undefined; this.size = value?.size; }
  data() { return this.value; }
  get(field) { return this.value?.[field]; }
}

class Ref {
  constructor(db, path) { this.db = db; this.path = path; this.id = path.split('/').at(-1); }
  collection(name) { return new Collection(this.db, `${this.path}/${name}`); }
  async get() { return new Snapshot(this.id, this.db.records.get(this.path)); }
  async create(value) {
    if (this.db.records.has(this.path)) throw new Error('already exists');
    this.db.records.set(this.path, value);
  }
  async update(value) {
    if (!this.db.records.has(this.path)) throw new Error('missing document');
    this.db.records.set(this.path, { ...this.db.records.get(this.path), ...value });
  }
}

class Query {
  constructor(db, path, filters = [], order = null, max = Infinity) {
    Object.assign(this, { db, path, filters, order, max });
  }
  where(field, operator, value) {
    return new Query(this.db, this.path, [...this.filters, { field, operator, value }], this.order, this.max);
  }
  orderBy(field, direction = 'asc') { return new Query(this.db, this.path, this.filters, { field, direction }, this.max); }
  limit(max) { return new Query(this.db, this.path, this.filters, this.order, max); }
  async get() {
    const prefix = `${this.path}/`;
    let docs = [...this.db.records.entries()]
      .filter(([path]) => path.startsWith(prefix) && !path.slice(prefix.length).includes('/'))
      .map(([path, value]) => new Snapshot(path.split('/').at(-1), value));
    docs = docs.filter((doc) => this.filters.every(({ field, operator, value }) => {
      const actual = doc.get(field);
      if (operator === '==') return actual === value;
      if (operator === '>=') return actual >= value;
      if (operator === '<=') return actual <= value;
      return false;
    }));
    if (this.order) docs.sort((a, b) => {
      const left = a.get(this.order.field);
      const right = b.get(this.order.field);
      const cmp = left < right ? -1 : left > right ? 1 : 0;
      return this.order.direction === 'desc' ? -cmp : cmp;
    });
    docs = docs.slice(0, this.max);
    return { docs, size: docs.length };
  }
}

class Collection extends Query {
  doc(id) {
    const docId = id || `generated-${++this.db.nextId}`;
    return new Ref(this.db, `${this.path}/${docId}`);
  }
}

class FakeDb {
  records = new Map();
  nextId = 0;
  collection(name) { return new Collection(this, name); }
  async runTransaction(callback) {
    const transaction = {
      get: (ref) => ref.get(),
      create: (ref, value) => ref.create(value),
      update: (ref, value) => ref.update(value),
    };
    return callback(transaction);
  }
}

function createService() {
  const db = new FakeDb();
  db.records.set('businesses/shop-1', { name: 'Boutique A', status: 'active' });
  db.records.set('businesses/shop-1/members/owner', { uid: 'owner', role: 'owner', status: 'active' });
  db.records.set('businesses/shop-1/members/staff', { uid: 'staff', role: 'member', status: 'active' });
  db.records.set('businesses/shop-1/members/viewer', { uid: 'viewer', role: 'viewer', status: 'active' });
  db.records.set('businesses/shop-2', { name: 'Autre boutique', status: 'active' });
  db.records.set('businesses/shop-2/members/other', { uid: 'other', role: 'owner', status: 'active' });
  const authorize = async (uid, businessId, permission) => {
    const member = db.records.get(`businesses/${businessId}/members/${uid}`);
    if (!db.records.has(`businesses/${businessId}`)) throw new AppError('Business missing', 404, 'BUSINESS_NOT_FOUND');
    assertBusinessPermission(member, permission);
  };
  return { db, service: new BusinessLedgerService({ dbProvider: () => db, authorize, clock: () => new Date('2026-12-11T12:00:00.000Z') }) };
}

describe('BusinessLedgerService', () => {
  test('enforces membership isolation and role permissions before reading or writing', async () => {
    const { db, service } = createService();
    await expect(service.createCashbox('staff', 'shop-1', { name: 'Espèces', type: 'cash' }))
      .rejects.toMatchObject({ code: 'BUSINESS_PERMISSION_DENIED' });
    await expect(service.listCashboxes('other', 'shop-1'))
      .rejects.toMatchObject({ code: 'BUSINESS_ACCESS_DENIED' });
    await expect(service.createJournalEntry('viewer', 'shop-1', {
      entryType: 'income', cashboxId: 'cash-1', amount: 1000, category: 'ventes',
    }, 'viewer-key-1'))
      .rejects.toMatchObject({ code: 'BUSINESS_PERMISSION_DENIED' });
    expect(db.records.has('businesses/shop-1/cashboxes/generated-1')).toBe(false);
  });

  test('makes journal creation idempotent and rejects key reuse with changed data', async () => {
    const { db, service } = createService();
    const cashbox = await service.createCashbox('owner', 'shop-1', {
      name: 'Espèces', type: 'cash', openingBalance: 10000,
    });
    const input = {
      entryType: 'income',
      cashboxId: cashbox.id,
      amount: 2500,
      category: 'ventes',
      date: '2026-12-11T12:00:00.000Z',
    };
    const first = await service.createJournalEntry('staff', 'shop-1', input, 'idem-key-0001');
    const replay = await service.createJournalEntry('staff', 'shop-1', input, 'idem-key-0001');
    expect(replay).toMatchObject({ id: first.id, replayed: true });
    expect(db.records.get(`businesses/shop-1/cashboxes/${cashbox.id}`).currentBalance).toBe(12500);
    expect([...db.records.keys()].filter((path) => path.includes('/journalEntries/'))).toHaveLength(1);
    await expect(service.createJournalEntry('staff', 'shop-1', { ...input, amount: 2600 }, 'idem-key-0001'))
      .rejects.toMatchObject({ code: 'IDEMPOTENCY_KEY_REUSED', statusCode: 409 });
    await expect(service.createJournalEntry('owner', 'shop-1', input, 'idem-key-0001'))
      .rejects.toMatchObject({ code: 'IDEMPOTENCY_KEY_OWNED', statusCode: 409 });
  });

  test('keeps transfers out of gross totals and reconciles both cashboxes', async () => {
    const { service } = createService();
    const source = await service.createCashbox('owner', 'shop-1', {
      name: 'Espèces', type: 'cash', openingBalance: 10000,
    });
    const target = await service.createCashbox('owner', 'shop-1', {
      name: 'Wave', type: 'mobile_money', provider: 'wave', openingBalance: 0,
    });
    const range = { startDate: '2026-12-11T00:00:00.000Z', endDate: '2026-12-11T23:59:59.999Z' };
    await service.createJournalEntry('staff', 'shop-1', {
      entryType: 'income', cashboxId: source.id, amount: 5000, category: 'ventes', date: '2026-12-11T08:00:00.000Z',
    }, 'income-key-0001');
    await service.createJournalEntry('staff', 'shop-1', {
      entryType: 'expense', cashboxId: source.id, amount: 1000, category: 'stock', date: '2026-12-11T09:00:00.000Z',
    }, 'expense-key-001');
    await service.createJournalEntry('staff', 'shop-1', {
      entryType: 'transfer', cashboxId: source.id, targetCashboxId: target.id, amount: 2000, date: '2026-12-11T10:00:00.000Z',
    }, 'transfer-key-001');

    const journal = await service.listJournalEntries('viewer', 'shop-1', range);
    expect(journal.totals).toMatchObject({ grossIncome: 5000, grossExpense: 1000, transferCount: 1 });
    const sourceSummary = await service.getCashboxSummary('viewer', 'shop-1', source.id, range);
    const targetSummary = await service.getCashboxSummary('viewer', 'shop-1', target.id, range);
    expect(sourceSummary.period).toMatchObject({ grossIncome: 5000, grossExpense: 1000, transfersOut: 2000 });
    expect(sourceSummary.reconciliation).toMatchObject({ expectedCurrentBalance: 12000, recordedCurrentBalance: 12000, balanced: true });
    expect(targetSummary.period).toMatchObject({ grossIncome: 0, grossExpense: 0, transfersIn: 2000 });
    expect(targetSummary.reconciliation).toMatchObject({ expectedCurrentBalance: 2000, recordedCurrentBalance: 2000, balanced: true });
  });

  test('compares monthly cashflow from the complete persisted journal', async () => {
    const { db, service } = createService();
    db.records.set('businesses/shop-1/cashboxes/cash-a', {
      name: 'Espèces', type: 'cash', openingBalance: 100, currentBalance: 110,
      currency: 'XOF', status: 'active', createdAt: new Date('2026-10-15T08:00:00.000Z'),
    });
    db.records.set('businesses/shop-1/journalEntries/nov-income', {
      entryType: 'income', cashboxId: 'cash-a', amount: 20, currency: 'XOF',
      createdAt: new Date('2026-11-10T12:00:00.000Z'),
      date: new Date('2026-11-10T12:00:00.000Z'),
    });
    db.records.set('businesses/shop-1/journalEntries/dec-expense', {
      entryType: 'expense', cashboxId: 'cash-a', amount: 10, currency: 'XOF',
      createdAt: new Date('2026-12-10T12:00:00.000Z'),
      date: new Date('2026-12-10T12:00:00.000Z'),
    });
    service.clock = () => new Date('2027-01-05T00:00:00.000Z');
    const result = await service.getCashComparison('viewer', 'shop-1', 'monthly', '2026-12', '2026-11');
    expect(result.complete).toBe(true);
    expect(result.changes).toMatchObject({ income: -20, expense: 10, closing: -10 });
    await expect(service.getCashComparison('other', 'shop-1', 'monthly', '2026-12', '2026-11'))
      .rejects.toMatchObject({ code: 'BUSINESS_ACCESS_DENIED' });
  });
});
