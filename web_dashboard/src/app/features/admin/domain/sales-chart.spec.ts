import { barChart, niceMax } from './sales-chart';

describe('sales chart geometry', () => {
  it('rounds the axis maximum up to a readable number', () => {
    expect(niceMax(0)).toBe(1);
    expect(niceMax(-5)).toBe(1);
    expect(niceMax(1)).toBe(1);
    expect(niceMax(3)).toBe(5);
    expect(niceMax(17)).toBe(20);
    expect(niceMax(2_100)).toBe(2_500);
    expect(niceMax(123_456)).toBe(200_000);
    expect(niceMax(600)).toBe(1_000);
  });

  it('lays out bars on a zero baseline with ticks and date labels', () => {
    const points = ['01', '02', '03', '04', '05'].map((day, index) => ({
      label: `2026-12-${day}`,
      value: [0, 50, 100, -10, 25][index],
    }));
    const chart = barChart(points, 600, 220, 50);

    expect(chart.max).toBe(100);
    expect(chart.bars).toHaveLength(5);
    const band = (chart.right - chart.left) / 5;
    expect(chart.bars[1].x).toBeCloseTo(chart.left + band + band * 0.14);
    expect(chart.bars[1].width).toBeCloseTo(band * 0.72);
    // The tallest bar reaches the top; empty and negative days stay flat.
    expect(chart.bars[2].y).toBe(chart.top);
    expect(chart.bars[2].height).toBe(chart.bottom - chart.top);
    expect(chart.bars[1].height).toBe((chart.bottom - chart.top) / 2);
    expect(chart.bars[0].height).toBe(0);
    expect(chart.bars[3].height).toBe(0);
    expect(chart.ticks.map((tick) => tick.value)).toEqual([0, 50, 100]);
    expect(chart.ticks[0].y).toBe(chart.bottom);
    expect(chart.xLabels.map((label) => [label.text, label.anchor])).toEqual([
      ['2026-12-01', 'start'],
      ['2026-12-03', 'middle'],
      ['2026-12-05', 'end'],
    ]);
  });

  it('labels short and empty series sensibly', () => {
    expect(barChart([]).bars).toEqual([]);
    expect(barChart([]).xLabels).toEqual([]);
    expect(barChart([{ label: 'a', value: 1 }]).xLabels.map((label) => label.text)).toEqual(['a']);
    expect(
      barChart([
        { label: 'a', value: 1 },
        { label: 'b', value: 2 },
      ]).xLabels.map((label) => label.text),
    ).toEqual(['a', 'b']);
  });
});
