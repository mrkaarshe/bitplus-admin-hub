import { useEffect, useRef, useState } from 'react';

export interface Point {
  day: string;
  value: string;
}

interface Props {
  title: string;
  /** What one bucket is, e.g. "per day". Shown under the title. */
  sub: string;
  points: Point[];
  format?: (n: number) => string;
  /** Counts: keep the axis on whole numbers. */
  integer?: boolean;
}

const H = 190;
const M = { top: 12, right: 14, bottom: 26, left: 44 };
const dayLabel = (d: string) => new Date(d).toLocaleDateString(undefined, { month: 'short', day: 'numeric' });

/** Rounds a maximum up to a tidy axis top (1, 2, 5 × 10ⁿ). */
function niceMax(v: number) {
  if (v <= 0) return 1;
  const pow = 10 ** Math.floor(Math.log10(v));
  return [1, 2, 5, 10].map((m) => m * pow).find((m) => m >= v)!;
}

/**
 * Single-series time line with a hover crosshair and tooltip. One series, so
 * the title names it and there is no legend.
 */
export default function LineChart({ title, sub, points, format = (n) => String(n), integer }: Props) {
  const box = useRef<HTMLDivElement>(null);
  const [width, setWidth] = useState(480);
  const [hover, setHover] = useState<number | null>(null);

  // Draw at the container's real pixel width so text never scales.
  useEffect(() => {
    const el = box.current!;
    const ro = new ResizeObserver(([entry]) => setWidth(Math.max(240, entry.contentRect.width)));
    ro.observe(el);
    return () => ro.disconnect();
  }, []);

  const values = points.map((p) => Number(p.value));
  let top = niceMax(Math.max(0, ...values));
  if (integer && top % 2) top += 1; // an even top keeps the middle gridline whole
  const innerW = width - M.left - M.right;
  const innerH = H - M.top - M.bottom;
  const x = (i: number) => M.left + (points.length > 1 ? (i / (points.length - 1)) * innerW : innerW / 2);
  const y = (v: number) => M.top + innerH - (v / top) * innerH;
  const path = values.map((v, i) => `${i ? 'L' : 'M'}${x(i).toFixed(1)},${y(v).toFixed(1)}`).join(' ');
  const total = values.reduce((a, b) => a + b, 0);
  const xTicks = [...new Set([0, Math.floor((points.length - 1) / 2), points.length - 1])].filter((i) => i >= 0);

  const onMove = (e: React.PointerEvent<SVGSVGElement>) => {
    const px = e.clientX - e.currentTarget.getBoundingClientRect().left;
    const i = Math.round(((px - M.left) / innerW) * (points.length - 1));
    setHover(Math.min(points.length - 1, Math.max(0, i)));
  };

  return (
    <div className="card chart">
      <div className="row between">
        <div>
          <h3>{title}</h3>
          <span className="muted small">{sub}</span>
        </div>
        <b className="num">{format(total)}</b>
      </div>
      <div className="chart-plot" ref={box}>
        <svg
          width={width}
          height={H}
          role="img"
          aria-label={`${title}: ${format(total)} in total, ${sub}`}
          onPointerMove={onMove}
          onPointerLeave={() => setHover(null)}
        >
          {[0, top / 2, top].map((t) => (
            <g key={t}>
              <line className="chart-grid" x1={M.left} x2={width - M.right} y1={y(t)} y2={y(t)} />
              <text className="chart-tick" x={M.left - 8} y={y(t)} textAnchor="end" dominantBaseline="middle">{format(t)}</text>
            </g>
          ))}
          {xTicks.map((i) => (
            <text key={i} className="chart-tick" x={x(i)} y={H - 6} textAnchor={i === 0 ? 'start' : i === points.length - 1 ? 'end' : 'middle'}>
              {dayLabel(points[i].day)}
            </text>
          ))}
          <path className="chart-line" d={path} />
          {hover !== null && (
            <>
              <line className="chart-cross" x1={x(hover)} x2={x(hover)} y1={M.top} y2={M.top + innerH} />
              <circle className="chart-dot" cx={x(hover)} cy={y(values[hover])} r={5} />
            </>
          )}
        </svg>
        {hover !== null && (
          <div className="chart-tip" style={{ left: Math.min(Math.max(x(hover), 60), width - 60), top: y(values[hover]) }}>
            <b className="num">{format(values[hover])}</b>
            <span>{dayLabel(points[hover].day)}</span>
          </div>
        )}
      </div>
    </div>
  );
}
