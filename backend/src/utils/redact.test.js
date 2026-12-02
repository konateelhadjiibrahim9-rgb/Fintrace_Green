const { redact } = require('./redact');
const { canExposeOtp, generateCode } = require('./otpSecurity');

describe('redact', () => {
  test('masks passwords, codes, tokens and images at any depth', () => {
    const out = redact({
      email: 'a@b.ci',
      password: 'secret',
      code: '123456',
      nested: { otpCode: '1', profileImage: 'A'.repeat(5000), keep: 'ok' },
      list: [{ token: 't', n: 1 }],
    });
    expect(out).toEqual({
      email: 'a@b.ci',
      password: '[MASQUÉ]',
      code: '[MASQUÉ]',
      nested: { otpCode: '[MASQUÉ]', profileImage: '[MASQUÉ]', keep: 'ok' },
      list: [{ token: '[MASQUÉ]', n: 1 }],
    });
  });

  test('truncates long strings and tolerates null / undefined', () => {
    expect(redact('x'.repeat(1000))).toMatch(/tronqué/);
    expect(redact(undefined)).toBeUndefined();
    expect(redact(null)).toBeNull();
  });
});

describe('otpSecurity', () => {
  const env = { ...process.env };
  afterEach(() => { process.env = { ...env }; });

  test('canExposeOtp needs development AND EXPOSE_DEV_OTP=true', () => {
    process.env.NODE_ENV = 'development'; delete process.env.EXPOSE_DEV_OTP;
    expect(canExposeOtp()).toBe(false);
    process.env.NODE_ENV = 'production'; process.env.EXPOSE_DEV_OTP = 'true';
    expect(canExposeOtp()).toBe(false);
    process.env.NODE_ENV = 'development'; process.env.EXPOSE_DEV_OTP = 'true';
    expect(canExposeOtp()).toBe(true);
  });

  test('generateCode always returns 6 digits', () => {
    for (let i = 0; i < 200; i += 1) expect(generateCode()).toMatch(/^\d{6}$/);
  });
});
