import { useMemo, useRef, useState, useLayoutEffect } from "preact/hooks";
import { cx, Empty } from "./basic.jsx";

const remPx = () => parseFloat(getComputedStyle(document.documentElement).fontSize) || 16;

export function VirtualList({ items = [], rowHeight = 2.25, render, overscan = 6, empty, class: extra, rowKey }) {
	const box = useRef(null);
	const [scroll, setScroll] = useState(0);
	const [height, setHeight] = useState(0);
	const row = rowHeight * remPx();
	useLayoutEffect(() => {
		const el = box.current;
		if (!el) return;
		setHeight(el.clientHeight);
		if (typeof ResizeObserver !== "function") return;
		const observer = new ResizeObserver(() => setHeight(el.clientHeight));
		observer.observe(el);
		return () => observer.disconnect();
	}, []);
	if (items.length === 0 && empty) return <Empty>{empty}</Empty>;
	const first = Math.max(0, Math.floor(scroll / row) - overscan);
	const last = Math.min(items.length, Math.ceil((scroll + height) / row) + overscan);
	const rows = [];
	for (let i = first; i < last; i++) {
		const item = items[i];
		rows.push(
			<div key={rowKey ? rowKey(item, i) : i} class="pl-vrow" style={{ top: i * row + "px", height: row + "px" }}>
				{render(item, i)}
			</div>
		);
	}
	return (
		<div class={cx("pl-vlist", extra)} ref={box} onScroll={(e) => setScroll(e.currentTarget.scrollTop)}>
			<div class="pl-vlist-inner" style={{ height: items.length * row + "px" }}>{rows}</div>
		</div>
	);
}

function compare(a, b) {
	if (typeof a === "number" && typeof b === "number") return a - b;
	return String(a === undefined || a === null ? "" : a).localeCompare(String(b === undefined || b === null ? "" : b), undefined, { numeric: true, sensitivity: "base" });
}

export function Table({ columns = [], rows = [], rowHeight = 2.25, rowKey, onRowClick, selected, empty, initialSort }) {
	const [sort, setSort] = useState(initialSort || null);
	const sorted = useMemo(() => {
		if (!sort) return rows;
		const column = columns.find((c) => c.key === sort.key);
		const get = column && column.value ? column.value : (row) => row[sort.key];
		const out = rows.slice();
		out.sort((a, b) => compare(get(a), get(b)) * (sort.desc ? -1 : 1));
		return out;
	}, [rows, sort, columns]);
	const template = columns.map((c) => (c.width ? c.width + "rem" : "minmax(0, 1fr)")).join(" ");
	const toggle = (column) => {
		if (column.sortable === false) return;
		setSort(sort && sort.key === column.key ? (sort.desc ? null : { key: column.key, desc: true }) : { key: column.key, desc: false });
	};
	return (
		<div class="pl-table">
			<div class="pl-table-head" style={{ gridTemplateColumns: template }}>
				{columns.map((c) => (
					<button key={c.key} type="button" class={cx("pl-th", c.align && "pl-align-" + c.align, c.sortable === false && "pl-static")} onClick={() => toggle(c)}>
						<span>{c.label}</span>
						{sort && sort.key === c.key && <span class={sort.desc ? "pl-sort-desc" : "pl-sort-asc"} />}
					</button>
				))}
			</div>
			<VirtualList items={sorted} rowHeight={rowHeight} empty={empty} rowKey={rowKey} class="pl-table-body" render={(row, i) => (
				<div class={cx("pl-tr", i % 2 === 1 && "pl-odd", onRowClick && "pl-clickable", selected !== undefined && rowKey && rowKey(row, i) === selected && "pl-selected")}
					style={{ gridTemplateColumns: template }} onClick={onRowClick ? () => onRowClick(row) : undefined}>
					{columns.map((c) => (
						<div key={c.key} class={cx("pl-td", c.align && "pl-align-" + c.align)}>{c.render ? c.render(row) : String(row[c.key] === undefined || row[c.key] === null ? "" : row[c.key])}</div>
					))}
				</div>
			)} />
		</div>
	);
}
