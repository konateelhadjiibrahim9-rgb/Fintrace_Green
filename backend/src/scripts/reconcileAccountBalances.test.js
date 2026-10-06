const { resolveApplyMode } = require('./reconcileAccountBalances');

describe('reconcile account balances write protection', () => {
  test('uses simulation by default', () => {
    expect(resolveApplyMode(['node', 'script.js'], {})).toBe(false);
  });

  test('refuses --apply without the explicit confirmation', () => {
    expect(() => resolveApplyMode(['node', 'script.js', '--apply'], {})).toThrow('Mode écriture refusé');
  });

  test('allows writes only with both independent confirmations', () => {
    expect(resolveApplyMode(
      ['node', 'script.js', '--apply'],
      { FINTRACE_RECONCILE_CONFIRM: 'I_UNDERSTAND_THIS_WRITES_TO_FIRESTORE' },
    )).toBe(true);
  });
});
