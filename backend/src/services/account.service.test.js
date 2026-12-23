jest.mock('../config/firebase', () => ({ getDb: jest.fn() }));
jest.mock('../utils/logger', () => ({ info: jest.fn(), warn: jest.fn(), error: jest.fn() }));
jest.mock('../middleware/errorHandler', () => ({
  AppError: class AppError extends Error {
    constructor(message, statusCode, code) {
      super(message);
      this.statusCode = statusCode;
      this.code = code;
    }
  },
}));
jest.mock('firebase-admin', () => ({
  firestore: { FieldValue: { increment: jest.fn() } },
}));

const { getDb } = require('../config/firebase');
const accountService = require('./account.service');

function snapshot(entries) {
  return {
    docs: entries.map(([id, data]) => ({ id, data: () => data })),
  };
}

function fakeDb(accountsByUser) {
  const users = Object.entries(accountsByUser).map(([userId, accounts]) => ({
    id: userId,
    ref: {
      collection: (name) => ({
        get: async () => snapshot(accounts[name] || []),
      }),
    },
  }));

  return {
    collection: (name) => {
      if (name !== 'users') throw new Error(`Unexpected collection: ${name}`);
      return {
        get: async () => ({ docs: users }),
        doc: (userId) => users.find((user) => user.id === userId)?.ref || {
          collection: () => ({ get: async () => snapshot([]) }),
        },
      };
    },
  };
}

describe('AccountService admin list options', () => {
  beforeEach(() => {
    getDb.mockReset();
    getDb.mockReturnValue(fakeDb({
      alice: {
        accounts: [
          ['bank-1', {
            name: 'Principal', type: 'checking', currency: 'XOF', isDefault: true,
            createdAt: new Date('2026-01-01T00:00:00.000Z'),
            updatedAt: new Date('2026-01-02T00:00:00.000Z'),
          }],
          ['bank-2', {
            name: 'Secondaire', type: 'savings', currency: 'EUR', isDefault: false,
            createdAt: new Date('2026-02-01T00:00:00.000Z'),
            updatedAt: new Date('2026-02-02T00:00:00.000Z'),
          }],
        ],
        mobileMoneyAccounts: [],
      },
    }));
  });

  test('keeps defaults and sorts only by the allowlisted account metadata', async () => {
    const result = await accountService.getAllAccounts({});
    expect(result.accounts.map((account) => account.id)).toEqual(['bank-2', 'bank-1']);
    expect(result.pagination).toEqual({ page: 1, limit: 20, total: 2, totalPages: 1 });

    const ascending = await accountService.getAllAccounts({ sortBy: 'currency', order: 'ASC' });
    expect(ascending.accounts.map((account) => account.id)).toEqual(['bank-2', 'bank-1']);
  });

  test('caps valid limits at 100 and rejects invalid pagination before database access', async () => {
    const capped = await accountService.getAllAccounts({ limit: '101' });
    expect(capped.pagination.limit).toBe(100);
    const callsBeforeInvalidPagination = getDb.mock.calls.length;

    for (const value of ['0', '-1', '1.5', '2items', '9007199254740992', ['1'], '']) {
      await expect(accountService.getAllAccounts({ page: value })).rejects.toMatchObject({
        statusCode: 400,
        code: 'INVALID_PAGINATION',
      });
    }
    expect(getDb).toHaveBeenCalledTimes(callsBeforeInvalidPagination);
  });

  test('rejects unknown sort fields and order values before database access', async () => {
    await expect(accountService.getAllAccounts({ sortBy: 'accountNumber' })).rejects.toMatchObject({
      statusCode: 400,
      code: 'INVALID_SORT_FIELD',
    });
    await expect(accountService.getAllAccounts({ order: 'sideways' })).rejects.toMatchObject({
      statusCode: 400,
      code: 'INVALID_SORT_ORDER',
    });
    expect(getDb).not.toHaveBeenCalled();
  });
});
