import type { AdminSalesReportModel } from './admin.models';
import {
  addDays,
  bangkokToday,
  csvField,
  dailySalesCsv,
  presetRange,
  rangeDays,
  returnRatePercent,
  salesCsvFileName,
  salesRangeError,
  satangToBahtDecimal,
  shopReturnsCsv,
  topListsCsv,
} from './sales-report';

describe('sales report domain', () => {
  it('uses Bangkok calendar days for today and the presets', () => {
    // 18:30 UTC on 9 Dec is 01:30 on 10 Dec in Bangkok.
    const now = new Date('2026-12-09T18:30:00Z');
    expect(bangkokToday(now)).toBe('2026-12-10');
    expect(bangkokToday(new Date('2026-12-09T16:59:59Z'))).toBe('2026-12-09');
    expect(presetRange(7, now)).toEqual({ from: '2026-12-04', to: '2026-12-10' });
    expect(presetRange(30, now)).toEqual({ from: '2026-11-11', to: '2026-12-10' });
    expect(rangeDays(presetRange(90, now))).toBe(90);
  });

  it('adds days across months and leap years', () => {
    expect(addDays('2024-02-28', 1)).toBe('2024-02-29');
    expect(addDays('2026-03-01', -1)).toBe('2026-02-28');
    expect(addDays('2026-12-31', 1)).toBe('2027-01-01');
  });

  it('validates custom ranges like the API', () => {
    expect(salesRangeError({ from: '2026-12-01', to: '2026-12-01' })).toBeNull();
    expect(salesRangeError({ from: '2023-03-01', to: '2024-02-29' })).toBeNull(); // 366 days
    expect(salesRangeError({ from: '', to: '2026-12-01' })).toContain('both');
    expect(salesRangeError({ from: '2026-02-30', to: '2026-03-01' })).toContain('real');
    expect(salesRangeError({ from: '2026-12-02', to: '2026-12-01' })).toContain('on or before');
    expect(salesRangeError({ from: '2023-03-01', to: '2024-03-01' })).toContain('366');
  });

  it('formats satang as exact baht decimals', () => {
    expect(satangToBahtDecimal(123_450)).toBe('1234.50');
    expect(satangToBahtDecimal(5)).toBe('0.05');
    expect(satangToBahtDecimal(-1_000)).toBe('-10.00');
    expect(satangToBahtDecimal(0)).toBe('0.00');
  });

  it('quotes CSV fields and neutralises spreadsheet formulas', () => {
    expect(csvField('Lamp Shop')).toBe('Lamp Shop');
    expect(csvField('Lamp, large')).toBe('"Lamp, large"');
    expect(csvField('The "best" lamp')).toBe('"The ""best"" lamp"');
    expect(csvField('line\nbreak')).toBe('"line\nbreak"');
    expect(csvField('=HYPERLINK("x")')).toBe(`"'=HYPERLINK(""x"")"`);
    expect(csvField('+66 shop')).toBe("'+66 shop");
    expect(csvField('@shop')).toBe("'@shop");
    // Numbers, including negative amounts, are left alone; formulas are not.
    expect(csvField(-3)).toBe('-3');
    expect(csvField('-50.00')).toBe('-50.00');
    expect(csvField('-2+3')).toBe("'-2+3");
    expect(csvField('ร้านโคมไฟ')).toBe('ร้านโคมไฟ');
  });

  it('exports the most returned shops with a guarded name and a decimal rate', () => {
    const report = {
      ...salesReportFixture(),
      shop_returns: [
        {
          seller_id: 's1',
          seller_name: '=HYPERLINK("x")',
          units_sold: 40,
          units_returned: 3,
          return_rate_bps: 750,
        },
        {
          seller_id: 's2',
          seller_name: 'Lamp Co',
          units_sold: 0,
          units_returned: 1,
          return_rate_bps: 0,
        },
      ],
    };
    expect(shopReturnsCsv(report)).toBe(
      'rank,seller_id,seller,units_sold,units_returned,return_rate_percent\r\n' +
        `1,s1,"'=HYPERLINK(""x"")",40,3,7.50\r\n` +
        '2,s2,Lamp Co,0,1,0.00\r\n',
    );
    expect(returnRatePercent(750)).toBe('7.5%');
    expect(returnRatePercent(10000)).toBe('100.0%');
    expect(salesCsvFileName('returns', report)).toBe('sales-returns-2026-12-01_2026-12-02.csv');
  });

  it('exports the daily rows and the top lists', () => {
    const report = salesReportFixture();
    expect(dailySalesCsv(report)).toBe(
      'date,gmv_baht,orders,units,commission_baht,refunds_baht,refund_count,cancelled_orders\r\n' +
        '2026-12-01,1000.00,1,2,50.00,0.00,0,1\r\n' +
        '2026-12-02,0.00,0,0,-50.00,200.00,1,0\r\n',
    );
    expect(topListsCsv(report)).toBe(
      'list,rank,id,name,seller,sales_baht,orders,units\r\n' +
        'seller,1,s1,Lamp Shop,Lamp Shop,1000.00,1,2\r\n' +
        `product,1,p1,'=Lamp,Lamp Shop,1000.00,1,2\r\n`,
    );
    expect(salesCsvFileName('daily', report)).toBe('sales-daily-2026-12-01_2026-12-02.csv');
  });
});

function salesReportFixture(): AdminSalesReportModel {
  return {
    from: '2026-12-01',
    to: '2026-12-02',
    timezone: 'Asia/Bangkok',
    totals: {
      gmv_satang: 100_000,
      orders: 1,
      units: 2,
      average_order_satang: 100_000,
      commission_satang: 0,
      refunds_satang: 20_000,
      refund_count: 1,
      cancelled_orders: 1,
      units_returned: 0,
    },
    daily: [
      {
        date: '2026-12-01',
        gmv_satang: 100_000,
        orders: 1,
        units: 2,
        commission_satang: 5_000,
        refunds_satang: 0,
        refund_count: 0,
        cancelled_orders: 1,
      },
      {
        date: '2026-12-02',
        gmv_satang: 0,
        orders: 0,
        units: 0,
        commission_satang: -5_000,
        refunds_satang: 20_000,
        refund_count: 1,
        cancelled_orders: 0,
      },
    ],
    top_sellers: [
      { seller_id: 's1', seller_name: 'Lamp Shop', gmv_satang: 100_000, orders: 1, units: 2 },
    ],
    top_products: [
      {
        product_id: 'p1',
        name: '=Lamp',
        seller_name: 'Lamp Shop',
        sales_satang: 100_000,
        units: 2,
        orders: 1,
      },
    ],
    shop_returns: [],
    cancel_reasons: [],
    points: {
      earned: 0,
      taken_back: 0,
      spent: 0,
      given_back: 0,
      expired: 0,
      outstanding: 0,
      owed: 0,
    },
    commission: { sales_satang: 5_000, reversals_satang: -5_000, net_satang: 0 },
  };
}
