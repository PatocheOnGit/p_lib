import { useState, useRef } from "preact/hooks";
import { formatNumber } from "../i18n.js";

const TONES = ["primary", "success", "warning", "info", "danger"];
const W = 1000;

export function niceScale(lo, hi, ticks = 4) {
	if (!isFinite(lo) || !isFinite(hi)) { lo = 0; hi = 1; }
	if (hi < lo) [lo, hi] = [hi, lo];
	if (hi === lo) {
		if (hi === 0) hi = 1; else { lo = Math.min(0, lo); hi = Math.max(0, hi); }
		if (hi === lo) hi = lo + 1;
	}
	const raw = (hi - lo) / ticks;
	const magnitude = Math.pow(10, Math.floor(Math.log10(raw)));
	let step = magnitude * 10;
	for (const f of [1, 2, 2.5, 5, 10]) {
		if (raw <= f * magnitude + 1e-12) { step = f * magnitude; break; }
	}
	return { lo: Math.floor(lo / step + 1e-9) * step, hi: Math.ceil(hi / step - 1e-9) * step, step };
}

function tone(series, i) {
	return "var(--pl-" + (series.tone || TONES[i % TONES.length]) + ")";
}

const defaultFormat = (v) => formatNumber(v, { maximumFractionDigits: Math.abs(v) < 10 ? 1 : 0 });

export function Chart({ kind = "line", series = [], labels = [], height = 12, min, max, format = defaultFormat }) {
	const [hover, setHover] = useState(-1);
	const box = useRef(null);
	const H = 400;
	let lo = Infinity, hi = -Infinity, n = 0;
	for (const s of series) {
		n = Math.max(n, s.values.length);
		for (const v of s.values) { if (v < lo) lo = v; if (v > hi) hi = v; }
	}
	if (kind !== "line") lo = Math.min(lo, 0);
	if (min !== undefined) lo = min;
	if (max !== undefined) hi = max;
	const scale = niceScale(lo, hi, 4);
	const y = (v) => H - ((v - scale.lo) / (scale.hi - scale.lo)) * H;
	const bars = kind === "bar";
	const slot = W / (bars ? Math.max(1, n) : Math.max(1, n - 1));
	const x = (i) => (bars ? (i + 0.5) * slot : i * slot);
	const ticks = [];
	for (let v = scale.lo; v <= scale.hi + scale.step / 2; v += scale.step) ticks.push(v);
	const base = y(Math.max(scale.lo, Math.min(0, scale.hi)));
	const onMove = (e) => {
		const r = box.current.getBoundingClientRect();
		const fx = ((e.clientX - r.left) / r.width) * W;
		const i = bars ? Math.floor(fx / slot) : Math.round(fx / slot);
		setHover(i >= 0 && i < n ? i : -1);
	};
	const every = Math.max(1, Math.ceil(n / 8));
	return (
		<div class="pl-chart" style={{ height: height + "rem" }}>
			<div class="pl-chart-y">{ticks.slice().reverse().map((v) => <span key={v}>{format(v)}</span>)}</div>
			<div class="pl-chart-plot">
				<div class="pl-chart-area" ref={box} onMouseMove={onMove} onMouseLeave={() => setHover(-1)}>
					<svg viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="none" class="pl-chart-svg">
						{ticks.map((v) => <line key={v} x1="0" x2={W} y1={y(v)} y2={y(v)} class="pl-chart-grid" />)}
						{bars && series.map((s, si) => s.values.map((v, i) => {
							const bw = (slot * 0.7) / series.length;
							const bx = x(i) - (bw * series.length) / 2 + si * bw;
							return <rect key={si + "-" + i} x={bx} width={Math.max(1, bw - 2)} y={Math.min(y(v), base)} height={Math.max(1, Math.abs(base - y(v)))} style={{ fill: tone(s, si) }} />;
						}))}
						{!bars && series.map((s, si) => {
							const points = s.values.map((v, i) => x(i) + "," + y(v)).join(" ");
							return (
								<g key={si}>
									{kind === "area" && s.values.length > 1 && <polygon points={`${x(0)},${base} ${points} ${x(s.values.length - 1)},${base}`} style={{ fill: tone(s, si) }} class="pl-chart-fill" />}
									<polyline points={points} style={{ stroke: tone(s, si) }} class="pl-chart-line" />
								</g>
							);
						})}
						{hover >= 0 && <line x1={x(hover)} x2={x(hover)} y1="0" y2={H} class="pl-chart-cursor" />}
					</svg>
					{hover >= 0 && (
						<div class="pl-chart-tip" style={{ left: Math.min(80, (x(hover) / W) * 100) + "%" }}>
							<strong>{labels[hover] !== undefined ? labels[hover] : "#" + (hover + 1)}</strong>
							{series.map((s, si) => s.values[hover] !== undefined && (
								<span key={si}><i style={{ background: tone(s, si) }} />{s.name}: {format(s.values[hover])}</span>
							))}
						</div>
					)}
				</div>
				<div class="pl-chart-x">{labels.map((l, i) => (i % every === 0 ? <span key={i} style={{ left: (x(i) / W) * 100 + "%" }}>{l}</span> : null))}</div>
			</div>
		</div>
	);
}

export function Donut({ slices = [], size = 9, format = defaultFormat }) {
	const total = slices.reduce((sum, s) => sum + Math.max(0, s.value), 0);
	let angle = -Math.PI / 2;
	const arcs = slices.map((s, i) => {
		const sweep = total > 0 ? (Math.max(0, s.value) / total) * Math.PI * 2 : 0;
		const a0 = angle, a1 = angle + Math.max(0, sweep - (slices.length > 1 ? 0.02 : 0));
		angle += sweep;
		const large = a1 - a0 > Math.PI ? 1 : 0;
		const p = (a, r) => (50 + Math.cos(a) * r).toFixed(3) + " " + (50 + Math.sin(a) * r).toFixed(3);
		const d = sweep >= Math.PI * 2 - 1e-6
			? "M 50 2 A 48 48 0 1 1 49.99 2 Z M 50 22 A 28 28 0 1 0 50.01 22 Z"
			: `M ${p(a0, 48)} A 48 48 0 ${large} 1 ${p(a1, 48)} L ${p(a1, 28)} A 28 28 0 ${large} 0 ${p(a0, 28)} Z`;
		return <path key={i} d={d} style={{ fill: tone(s, i) }} />;
	});
	return (
		<div class="pl-donut">
			<svg viewBox="0 0 100 100" style={{ width: size + "rem", height: size + "rem" }}>
				{total > 0 ? arcs : <circle cx="50" cy="50" r="38" class="pl-donut-empty" />}
			</svg>
			<ul class="pl-donut-legend">
				{slices.map((s, i) => (
					<li key={i}><i style={{ background: tone(s, i) }} />{s.label}<span>{format(s.value)}{total > 0 ? ` (${Math.round((s.value / total) * 100)} %)` : ""}</span></li>
				))}
			</ul>
		</div>
	);
}

export function Sparkline({ values = [], tone: t = "primary", height = 2 }) {
	if (values.length < 2) return <svg class="pl-sparkline" style={{ height: height + "rem" }} />;
	const lo = Math.min(...values), hi = Math.max(...values);
	const span = hi - lo || 1;
	const points = values.map((v, i) => (i / (values.length - 1)) * 100 + "," + (30 - ((v - lo) / span) * 28 - 1)).join(" ");
	return (
		<svg class="pl-sparkline" viewBox="0 0 100 30" preserveAspectRatio="none" style={{ height: height + "rem" }}>
			<polyline points={points} class="pl-chart-line" style={{ stroke: "var(--pl-" + t + ")" }} />
		</svg>
	);
}
