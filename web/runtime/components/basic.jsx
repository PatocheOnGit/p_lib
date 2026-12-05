import { useEffect, useRef, useState, useId } from "preact/hooks";
import { registerPortal } from "../portals.js";
import { env } from "../bridge.js";

export function cx(...parts) {
	return parts.filter(Boolean).join(" ");
}

const ICON_NAME = /^[a-z0-9_]{1,48}$/;

export function Icon({ name, size = 16, class: extra }) {
	if (!ICON_NAME.test(String(name))) return null;
	const file = size > 32 ? 64 : size > 16 ? 32 : 16;
	return <img class={cx("pl-icon", extra)} src={`${env.assets}materials/p_lib/icons/${file}/${name}.png`} style={{ width: size / 16 + "rem", height: size / 16 + "rem" }} alt="" draggable={false} />;
}

export function Spinner({ size = 16 }) {
	return <span class="pl-spinner" style={{ width: size / 16 + "rem", height: size / 16 + "rem" }} role="progressbar" />;
}

export function Button({ variant = "primary", size, icon, loading, disabled, onClick, type = "button", children, title, class: extra }) {
	return (
		<button type={type} title={title} class={cx("pl-btn", "pl-btn-" + variant, size && "pl-btn-" + size, !children && "pl-btn-icon", extra)} disabled={disabled || loading} onClick={onClick}>
			{loading ? <Spinner size={14} /> : icon && <Icon name={icon} size={16} />}
			{children && <span>{children}</span>}
		</button>
	);
}

export function Stack({ dir = "col", gap = 2, align, justify, wrap, grow, pad, class: extra, style, children }) {
	const s = Object.assign({ gap: gap * 0.25 + "rem", alignItems: align, justifyContent: justify, flexWrap: wrap ? "wrap" : undefined, flexGrow: grow ? 1 : undefined, padding: pad !== undefined ? pad * 0.25 + "rem" : undefined }, style);
	return <div class={cx("pl-stack", dir === "row" ? "pl-row" : "pl-col", extra)} style={s}>{children}</div>;
}

export function Grid({ min = 14, gap = 3, children, class: extra }) {
	return <div class={cx("pl-grid", extra)} style={{ gap: gap * 0.25 + "rem", gridTemplateColumns: `repeat(auto-fill, minmax(${min}rem, 1fr))` }}>{children}</div>;
}

export function Card({ title, icon, actions, padded = true, class: extra, children }) {
	return (
		<section class={cx("pl-card", extra)}>
			{(title || actions) && (
				<header class="pl-card-head">
					{icon && <Icon name={icon} size={16} />}
					<h3>{title}</h3>
					{actions && <div class="pl-card-actions">{actions}</div>}
				</header>
			)}
			<div class={padded ? "pl-card-body" : undefined}>{children}</div>
		</section>
	);
}

export function Text({ tone, size, weight, class: extra, children }) {
	return <span class={cx("pl-text", tone && "pl-tone-" + tone, size && "pl-size-" + size, weight && "pl-weight-" + weight, extra)}>{children}</span>;
}

export function Heading({ level = 2, children }) {
	const Tag = "h" + Math.min(4, Math.max(1, level));
	return <Tag class="pl-heading">{children}</Tag>;
}

export function Badge({ tone = "neutral", children }) {
	return <span class={"pl-badge pl-badge-" + tone}>{children}</span>;
}

export function Empty({ icon = "info", children }) {
	return (
		<div class="pl-empty">
			<Icon name={icon} size={32} />
			<span>{children}</span>
		</div>
	);
}

export function Progress({ value = 0, max = 1, indeterminate, tone = "primary" }) {
	const pct = Math.max(0, Math.min(1, value / (max || 1))) * 100;
	return (
		<div class={cx("pl-progress", indeterminate && "pl-progress-indeterminate")} role="progressbar" aria-valuenow={indeterminate ? undefined : pct}>
			<div class={"pl-progress-bar pl-bg-" + tone} style={indeterminate ? undefined : { width: pct + "%" }} />
		</div>
	);
}

export function Tooltip({ text, children }) {
	return <span class="pl-tooltip" data-tip={text}>{children}</span>;
}

function usePortal(kind, props) {
	const ref = useRef(null);
	const id = useId();
	const json = JSON.stringify(props);
	useEffect(() => registerPortal(id, ref.current, Object.assign({ kind }, props)), [id, json]);
	return ref;
}

export function Avatar({ steamid, size = 32, round }) {
	const ref = usePortal("avatar", { sid: String(steamid || "") });
	return <div ref={ref} class={cx("pl-portal", round && "pl-round")} style={{ width: size / 16 + "rem", height: size / 16 + "rem" }} />;
}

export function Model({ model, spin = true, fov = 40, width = 160, height = 160 }) {
	const ref = usePortal("model", { model, spin, fov });
	return <div ref={ref} class="pl-portal" style={{ width: width / 16 + "rem", height: height / 16 + "rem" }} />;
}

export function SpawnIcon({ model, skin = 0, size = 64 }) {
	const ref = usePortal("spawnicon", { model, skin });
	return <div ref={ref} class="pl-portal" style={{ width: size / 16 + "rem", height: size / 16 + "rem" }} />;
}

export function useDebounced(value, ms = 200) {
	const [out, setOut] = useState(value);
	useEffect(() => {
		const timer = setTimeout(() => setOut(value), ms);
		return () => clearTimeout(timer);
	}, [value, ms]);
	return out;
}
