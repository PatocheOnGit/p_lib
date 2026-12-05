import { signal } from "@preact/signals";

const signals = new Map();

function slot(path) {
	let s = signals.get(path);
	if (!s) signals.set(path, (s = signal(undefined)));
	return s;
}

export const store = {
	signal: slot,
	get(path, fallback) {
		const value = slot(path).value;
		return value === undefined ? fallback : value;
	},
	peek(path, fallback) {
		const value = slot(path).peek();
		return value === undefined ? fallback : value;
	},
	set(path, value) {
		slot(String(path)).value = value;
	},
	update(path, fn) {
		const s = slot(path);
		s.value = fn(s.peek());
	},
	keys() {
		return [...signals.keys()];
	},
};

export function useStore(path, fallback) {
	return store.get(path, fallback);
}
