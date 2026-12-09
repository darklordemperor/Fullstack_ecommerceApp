import {
  bahtToSatang,
  formatBahtExact,
  remainingCouponUses,
  satangToBahtInput,
} from './admin-display';

describe('remainingCouponUses', () => {
  it('does not count reservations twice', () => {
    expect(remainingCouponUses({ max_uses: 10, used_count: 4, reserved_count: 2 })).toBe('4');
  });

  it('reports an unlimited quota when max uses is zero', () => {
    expect(remainingCouponUses({ max_uses: 0, used_count: 50, reserved_count: 2 })).toBe(
      'Unlimited',
    );
  });
});

describe('payout amounts', () => {
  it('converts typed baht to whole satang without floating point error', () => {
    expect(bahtToSatang('1250')).toBe(125000);
    expect(bahtToSatang(' 1,250.5 ')).toBe(125050);
    expect(bahtToSatang('0.07')).toBe(7);
    expect(bahtToSatang('19.99')).toBe(1999);
    expect(bahtToSatang('0')).toBe(0);
  });

  it('rejects amounts that are not plain baht with up to two decimals', () => {
    expect(bahtToSatang('')).toBeNull();
    expect(bahtToSatang('-5')).toBeNull();
    expect(bahtToSatang('1.234')).toBeNull();
    expect(bahtToSatang('1e3')).toBeNull();
    expect(bahtToSatang('abc')).toBeNull();
    expect(bahtToSatang('9'.repeat(20))).toBeNull();
  });

  it('prefills an input with the exact baht amount', () => {
    expect(satangToBahtInput(125000)).toBe('1250');
    expect(satangToBahtInput(125050)).toBe('1250.50');
    expect(satangToBahtInput(7)).toBe('0.07');
  });

  it('formats payouts to the satang', () => {
    expect(formatBahtExact(125050)).toContain('1,250.50');
  });
});
