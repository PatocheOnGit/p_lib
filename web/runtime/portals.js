import { send, on } from "./bridge.js";

const entries = new Map();
let scheduled = false;
let last = "";
let observer = null;

function measure() {
	scheduled = false;
	const items = [];
	for (const [key, entry] of entries) {
		const el = entry.el;
		if (!el || !el.isConnected) continue;
		const r = el.getBoundingClientRect();
		const clip = entry.clip ? entry.clip.getBoundingClientRect() : null;
		let visible = r.width > 0 && r.height > 0;
		if (clip) visible = visible && r.bottom > clip.top && r.top < clip.bottom && r.right > clip.left && r.left < clip.right;
		items.push(Object.assign({ k: key, x: Math.round(r.left), y: Math.round(r.top), w: Math.round(r.width), h: Math.round(r.height), v: visible }, entry.props));
	}
	const text = JSON.stringify(items);
	if (text === last) return;
	last = text;
	send("_portal", { items });
}

export function schedulePortals() {
	if (scheduled || entries.size === 0 && last === "[]") return;
	scheduled = true;
	requestAnimationFrame(measure);
}

function closestScroller(el) {
	for (let node = el.parentElement; node; node = node.parentElement) {
		const style = getComputedStyle(node);
		if (/(auto|scroll|hidden)/.test(style.overflowY + style.overflowX)) return node;
	}
	return null;
}

export function registerPortal(key, el, props) {
	if (!observer && typeof ResizeObserver === "function") observer = new ResizeObserver(schedulePortals);
	const entry = { el, props, clip: closestScroller(el) };
	entries.set(key, entry);
	if (observer) observer.observe(el);
	schedulePortals();
	return () => {
		if (entries.get(key) === entry) entries.delete(key);
		if (observer) observer.unobserve(el);
		schedulePortals();
	};
}

window.addEventListener("scroll", schedulePortals, { capture: true, passive: true });
window.addEventListener("resize", schedulePortals);
on("_batch", schedulePortals);
