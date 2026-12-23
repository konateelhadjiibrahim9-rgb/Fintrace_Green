const test = require('node:test');
const assert = require('node:assert/strict');

class AppError extends Error {
  constructor(message, statusCode, code) { super(message); this.statusCode = statusCode; this.code = code; }
}

const access = { permissions: new Map() };
const configPath = require.resolve('../config/firebase');
const errorPath = require.resolve('../middleware/errorHandler');
const businessPath = require.resolve('./business.service');
require.cache[configPath] = { id: configPath, filename: configPath, loaded: true, exports: { getDb: () => access.db } };
require.cache[errorPath] = { id: errorPath, filename: errorPath, loaded: true, exports: { AppError } };
require.cache[businessPath] = {
  id: businessPath, filename: businessPath, loaded: true,
  exports: { requirePermission: async (uid, businessId, permission) => {
    if (!access.permissions.has(`${businessId}:${uid}:${permission}`)) throw new AppError('Denied', 403, 'BUSINESS_PERMISSION_DENIED');
  } },
};
const { BusinessObligationsService, validateCreate } = require('./business-obligations.service');
const { assertBusinessPermission } = require('./business.policy');

class Snapshot {
  constructor(id, value) { this.id = id; this.value = value; this.exists = value !== undefined; }
  data() { return this.value; }
}
class Ref {
  constructor(db, path) { this.db = db; this.path = path; this.id = path.split('/').at(-1); }
  collection(name) { return new Collection(this.db, `${this.path}/${name}`); }
  async get() { return new Snapshot(this.id, this.db.records.get(this.path)); }
  async create(value) {
    if (this.db.records.has(this.path)) throw new Error('already exists');
    this.db.records.set(this.path, value);
  }
}
class Query {
  constructor(db, path, order = null) { this.db = db; this.path = path; this.order = order; }
  orderBy(field, direction = 'asc') { return new Query(this.db, this.path, { field, direction }); }
  async get() {
    const prefix = `${this.path}/`;
    let docs = [...this.db.records.entries()]
      .filter(([path]) => path.startsWith(prefix) && !path.slice(prefix.length).includes('/'))
      .map(([path, value]) => new Snapshot(path.split('/').at(-1), value));
    if (this.order) docs.sort((a, b) => {
      const left = a.data()[this.order.field];
      const right = b.data()[this.order.field];
      return (left < right ? -1 : left > right ? 1 : 0) * (this.order.direction === 'desc' ? -1 : 1);
    });
    return { docs };
  }
}
class Collection extends Query {
  doc(id) { return new Ref(this.db, `${this.path}/${id || `generated-${++this.db.nextId}`}`); }
}
class FakeDb {
  records = new Map();
  nextId = 0;
  collection(name) { return new Collection(this, name); }
  async runTransaction(callback) {
    return callback({
      get: (ref) => ref.get(),
      create: (ref, value) => ref.create(value),
      update: async (ref, value) => {
        const prior = this.records.get(ref.path);
        if (!prior) throw new Error('missing document');
        this.records.set(ref.path, { ...prior, ...value });
      },
    });
  }
}

test('document PME, règlements partiels et rejeu idempotent', async () => {
  const db = new FakeDb();
  access.db = db;
  access.permissions = new Map([
    ['shop:owner:read', true], ['shop:owner:obligations:manage', true],
    ['shop:member:journal:write', true],
  ]);
  const service = new BusinessObligationsService({ dbProvider: () => db, clock: () => new Date('2026-12-31T12:00:00.000Z') });
  const payable = await service.create('owner', 'shop', 'payable', {
    counterpartyName: 'Fournisseur fictif', reference: 'FAC-001', initialAmount: 10000, dueDate: '2027-01-31',
  }, 'create-payable-001');
  const createReplay = await service.create('owner', 'shop', 'payable', {
    counterpartyName: 'Fournisseur fictif', reference: 'FAC-001', initialAmount: 10000, dueDate: '2027-01-31',
  }, 'create-payable-001');
  assert.equal(createReplay.id, payable.id);
  assert.equal(createReplay.replayed, true);
  const receivable = await service.create('owner', 'shop', 'receivable', {
    counterpartyName: 'Client fictif', initialAmount: 9000, dueDate: null,
  }, 'create-receivable-01');
  assert.equal(payable.openAmount, 10000);
  assert.equal(receivable.openAmount, 9000);

  const first = await service.settle('owner', 'shop', 'payable', payable.id, { amount: 2500, date: '2026-12-20' }, 'payable-key-01');
  assert.equal(first.document.openAmount, 7500);
  const replay = await service.settle('owner', 'shop', 'payable', payable.id, { amount: 2500, date: '2026-12-20' }, 'payable-key-01');
  assert.equal(replay.replayed, true);
  assert.equal((await service.get('owner', 'shop', 'payable', payable.id)).settlements.length, 1);
  await assert.rejects(
    service.settle('owner', 'shop', 'payable', payable.id, { amount: 7501, date: '2026-12-21' }, 'payable-key-02'),
    { code: 'SETTLEMENT_EXCEEDS_BALANCE', statusCode: 409 },
  );
  await assert.rejects(
    service.list('outsider', 'shop', 'payable'),
    { code: 'BUSINESS_PERMISSION_DENIED', statusCode: 403 },
  );
  await assert.rejects(
    service.create('member', 'shop', 'payable', { counterpartyName: 'Client', initialAmount: 100 }, 'member-key-001'),
    { code: 'BUSINESS_PERMISSION_DENIED', statusCode: 403 },
  );
  const listed = await service.list('owner', 'shop', 'payable', '2026-12-31');
  assert.equal(listed.aging.total, 7500);
});

test('refuse montants non entiers et dates civiles impossibles', () => {
  assert.throws(() => validateCreate({ counterpartyName: 'Client', initialAmount: 0 }), { code: 'INVALID_XOF_AMOUNT' });
  assert.throws(() => validateCreate({ counterpartyName: 'Client', initialAmount: 100.5 }), { code: 'INVALID_XOF_AMOUNT' });
  assert.throws(() => validateCreate({ counterpartyName: 'Client', initialAmount: 100, dueDate: '2027-02-30' }), { code: 'INVALID_OBLIGATION_DATE' });
});

test('réserve la gestion des échéances aux rôles de gestion', () => {
  assert.doesNotThrow(() => assertBusinessPermission({ role: 'manager', status: 'active' }, 'obligations:manage'));
  assert.throws(() => assertBusinessPermission({ role: 'member', status: 'active' }, 'obligations:manage'), {
    code: 'BUSINESS_PERMISSION_DENIED',
  });
});
