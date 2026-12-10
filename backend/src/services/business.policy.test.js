const {
  validateBusinessInput,
  validateMemberInput,
  assertCanManageMembers,
  assertCanUseBusiness,
} = require('./business.policy');

describe('business policy', () => {
  test('normalizes and validates the AEJ XOF business profile', () => {
    expect(validateBusinessInput({ name: '  Boutique A  ' })).toEqual({
      name: 'Boutique A', legalName: null, businessType: 'merchant', currency: 'XOF',
    });
  });

  test.each([
    [{ name: 'A' }, 'INVALID_BUSINESS_NAME'],
    [{ name: 'Valid Shop', currency: 'EUR' }, 'INVALID_BUSINESS_CURRENCY'],
    [{ name: 'Valid Shop', businessType: 'unknown' }, 'INVALID_BUSINESS_TYPE'],
    [{ name: 'Valid Shop', legalName: ' ' }, 'INVALID_LEGAL_NAME'],
  ])('rejects invalid business input %#', (input, code) => {
    expect(() => validateBusinessInput(input)).toThrow(expect.objectContaining({ code }));
  });

  test('normalizes member emails and only accepts non-owner roles', () => {
    expect(validateMemberInput({ email: ' USER@Example.ci ', role: 'Manager' })).toEqual({
      email: 'user@example.ci', role: 'manager',
    });
    expect(() => validateMemberInput({ email: 'bad', role: 'owner' })).toThrow(
      expect.objectContaining({ code: 'INVALID_MEMBER_EMAIL' }),
    );
    expect(() => validateMemberInput({ email: 'user@example.ci', role: 'owner' })).toThrow(
      expect.objectContaining({ code: 'INVALID_MEMBER_ROLE' }),
    );
  });

  test('only the active owner manages members; inactive members have no access', () => {
    expect(() => assertCanManageMembers('owner')).not.toThrow();
    expect(() => assertCanManageMembers('admin')).toThrow(
      expect.objectContaining({ code: 'BUSINESS_OWNER_REQUIRED' }),
    );
    expect(() => assertCanUseBusiness({ role: 'viewer', status: 'active' })).not.toThrow();
    expect(() => assertCanUseBusiness({ role: 'owner', status: 'removed' })).toThrow(
      expect.objectContaining({ code: 'BUSINESS_ACCESS_DENIED' }),
    );
  });
});
