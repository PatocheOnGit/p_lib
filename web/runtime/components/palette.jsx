import { useEffect, useMemo, useRef, useState } from "preact/hooks";
import { cx, Icon } from "./basic.jsx";

const fold = (s) => String(s).normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
const SEPARATORS = " -_./";

// Same scoring as PLib.Text.Fuzzy: letters in order, bonus at word starts and for runs.
export function fuzzy(query, text) {
	const q = fold(query), c = fold(text);
	if (!q) return 0;
	let score = 0, qi = 0, streak = 0, previous = -2;
	for (let ci = 0; ci < c.length && qi < q.length; ci++) {
		if (c[ci] !== q[qi]) continue;
		let bonus = 1;
		if (ci === 0) bonus += 8;
		else if (SEPARATORS.includes(c[ci - 1])) bonus += 6;
		if (previous === ci - 1) { streak++; bonus += streak * 3; } else streak = 0;
		score += bonus;
		previous = ci;
		qi++;
	}
	return qi < q.length ? null : score - (c.length - q.length) * 0.1;
}

export function fuzzySearch(query, items, text = (i) => i.label, limit = 50) {
	if (!query) return items.slice(0, limit);
	return items
		.map((item, index) => ({ item, index, score: fuzzy(query, text(item)) }))
		.filter((r) => r.score !== null)
		.sort((a, b) => b.score - a.score || a.index - b.index)
		.slice(0, limit)
		.map((r) => r.item);
}

export function useHotkey(combo, fn) {
	const ref = useRef(fn);
	ref.current = fn;
	useEffect(() => {
		const parts = combo.toLowerCase().split("+");
		const key = parts.pop();
		const onKey = (e) => {
			if (e.key.toLowerCase() !== key) return;
			if (parts.includes("ctrl") !== (e.ctrlKey || e.metaKey)) return;
			if (parts.includes("shift") !== e.shiftKey) return;
			e.preventDefault();
			ref.current(e);
		};
		document.addEventListener("keydown", onKey);
		return () => document.removeEventListener("keydown", onKey);
	}, [combo]);
}

export function CommandPalette({ open, items = [], onRun, onClose, placeholder = "" }) {
	const [query, setQuery] = useState("");
	const [selected, setSelected] = useState(0);
	const input = useRef(null);
	const shown = useMemo(() => fuzzySearch(query, items, (i) => i.label + " " + (i.hint || "") + " " + (i.keywords || ""), 9), [query, items]);
	useEffect(() => {
		if (!open) return;
		setQuery("");
		setSelected(0);
		if (input.current) input.current.focus();
	}, [open]);
	if (!open) return null;
	const run = (item) => {
		if (!item) return;
		if (onClose) onClose();
		if (onRun) onRun(item);
	};
	const onKeyDown = (e) => {
		if (e.key === "ArrowDown") { e.preventDefault(); setSelected((s) => Math.min(shown.length - 1, s + 1)); }
		else if (e.key === "ArrowUp") { e.preventDefault(); setSelected((s) => Math.max(0, s - 1)); }
		else if (e.key === "Enter") { e.preventDefault(); run(shown[selected]); }
		else if (e.key === "Escape") { e.preventDefault(); if (onClose) onClose(); }
	};
	return (
		<div class="pl-modal-backdrop pl-palette-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget && onClose) onClose(); }}>
			<div class="pl-palette" role="dialog">
				<div class="pl-input-wrap">
					<Icon name="search" size={16} class="pl-input-icon" />
					<input ref={input} class="pl-input pl-input-with-icon" value={query} placeholder={placeholder} maxLength={64} spellcheck={false}
						onInput={(e) => { setQuery(e.currentTarget.value); setSelected(0); }} onKeyDown={onKeyDown} />
				</div>
				<ul class="pl-palette-list" role="listbox">
					{shown.map((item, i) => (
						<li key={item.id} role="option" class={cx(i === selected && "pl-active")} onMouseEnter={() => setSelected(i)} onMouseDown={(e) => { e.preventDefault(); run(item); }}>
							{item.icon && <Icon name={item.icon} size={20} />}
							<span class="pl-palette-label">{item.label}</span>
							{item.hint && <span class="pl-palette-hint">{item.hint}</span>}
						</li>
					))}
				</ul>
			</div>
		</div>
	);
}
