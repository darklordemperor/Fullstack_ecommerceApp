/** A value to draw as one bar, labelled by its date. */
export interface ChartPoint {
  readonly label: string;
  readonly value: number;
}

export interface ChartBar extends ChartPoint {
  readonly x: number;
  readonly y: number;
  readonly width: number;
  readonly height: number;
}

export interface ChartTick {
  readonly y: number;
  readonly value: number;
}

export interface ChartXLabel {
  readonly x: number;
  readonly text: string;
  readonly anchor: 'start' | 'middle' | 'end';
}

/** Everything a plain SVG bar chart needs, in viewBox units. */
export interface BarChartGeometry {
  readonly width: number;
  readonly height: number;
  readonly left: number;
  readonly right: number;
  readonly top: number;
  readonly bottom: number;
  readonly max: number;
  readonly bars: readonly ChartBar[];
  readonly ticks: readonly ChartTick[];
  readonly xLabels: readonly ChartXLabel[];
}

/** The smallest 1, 2, 2.5 or 5 times a power of ten that is at least `value`. */
export function niceMax(value: number): number {
  if (!(value > 0)) return 1;
  const magnitude = 10 ** Math.floor(Math.log10(value));
  const step = [1, 2, 2.5, 5, 10].find((candidate) => candidate * magnitude >= value) ?? 10;
  return step * magnitude;
}

/**
 * Lays out one bar per point with a zero baseline, three horizontal grid
 * ticks and the first, middle and last labels on the x axis. Negative values
 * draw as empty bars.
 */
export function barChart(
  points: readonly ChartPoint[],
  width = 640,
  height = 220,
  left = 72,
): BarChartGeometry {
  const top = 12;
  const right = width - 8;
  const bottom = height - 28;
  const plotHeight = bottom - top;
  const max = niceMax(Math.max(0, ...points.map((point) => point.value)));
  const band = points.length ? (right - left) / points.length : 0;
  const barWidth = Math.max(1, band * 0.72);
  const bars = points.map((point, index) => {
    const barHeight = (Math.max(0, point.value) / max) * plotHeight;
    return {
      ...point,
      x: left + index * band + (band - barWidth) / 2,
      y: bottom - barHeight,
      width: barWidth,
      height: barHeight,
    };
  });
  const ticks = [0, 0.5, 1].map((share) => ({
    value: max * share,
    y: bottom - share * plotHeight,
  }));
  const xLabels: ChartXLabel[] = [];
  if (points.length) {
    xLabels.push({ x: left, text: points[0].label, anchor: 'start' });
    if (points.length >= 5) {
      const middle = Math.floor(points.length / 2);
      xLabels.push({
        x: left + (middle + 0.5) * band,
        text: points[middle].label,
        anchor: 'middle',
      });
    }
    if (points.length > 1) {
      xLabels.push({ x: right, text: points[points.length - 1].label, anchor: 'end' });
    }
  }
  return { width, height, left, right, top, bottom, max, bars, ticks, xLabels };
}
