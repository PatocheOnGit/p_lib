import { batch } from "@preact/signals";
import { store } from "./store.js";
import { i18n } from "./i18n.js";

const queue = [];
const pending = new Map();
const listeners = new Map();
let nextId = 1;
let connected = false;
let mountFn = null;
let errorBudget = 5;

export const env = { app: "", view: 0, lang: "en", motion: true, paused: false, dev: false, assets: "asset://garrysmod/" };
export const devHandlers = {};

function native() {
	return typeof window.plib === "object" && window.plib && typeof window.plib.send === "function" ? window.plib : null;
}

function post(type, data, id) {
	const message = id ? { t: type, d: data, id } : { t: type, d: data };
	const target = native();
	if (env.dev && !target) return devAnswer(message);
	if (!connected || !target) {
		queue.push(message);
		return;
	}
	target.send(JSON.stringify(message));
}

function devAnswer(message) {
	const fn = devHandlers[message.t];
	if (!fn) {
		if (message.t[0] !== "_") console.debug("[p_lib dev] no handler for", message.t, message.d);
		if (message.id) setTimeout(() => recv([{ op: "reply", id: message.id, ok: false, error: "no dev handler" }]), 0);
		return;
	}
	Promise.resolve()
		.then(() => fn(message.d))
		.then(
			(data) => message.id && recv([{ op: "reply", id: message.id, ok: true, data }]),
			(err) => message.id && recv([{ op: "reply", id: message.id, ok: false, error: String(err && err.message || err) }])
		);
}

export function send(type, data) {
	post(type, data === undefined ? null : data);
}

export function request(type, data, timeout = 10000) {
	const id = nextId++;
	return new Promise((resolve, reject) => {
		const timer = setTimeout(() => {
			pending.delete(id);
			reject(new Error("timeout"));
		}, timeout);
		pending.set(id, { resolve, reject, timer });
		post(type, data === undefined ? null : data, id);
	});
}

export function on(event, fn) {
	let set = listeners.get(event);
	if (!set) listeners.set(event, (set = new Set()));
	set.add(fn);
	return () => set.delete(fn);
}

function emit(event, data) {
	const set = listeners.get(event);
	if (set) for (const fn of [...set]) {
		try { fn(data); } catch (err) { report(err); }
	}
}

const ops = {
	set(op) { store.set(op.path, op.value); },
	event(op) { emit(op.name, op.data); },
	reply(op) {
		const entry = pending.get(op.id);
		if (!entry) return;
		pending.delete(op.id);
		clearTimeout(entry.timer);
		if (op.ok) entry.resolve(op.data); else entry.reject(new Error(op.error || "failed"));
	},
	pause(op) {
		env.paused = op.value === true;
		document.documentElement.classList.toggle("pl-paused", env.paused);
	},
	tokens(op) { setStyle("plib-tokens", op.css); },
	phrases(op) {
		i18n.load(op.lang, op.phrases);
		env.lang = op.lang;
	},
};

function recv(batchOps) {
	if (!Array.isArray(batchOps)) return;
	batch(() => {
		for (const op of batchOps) {
			const fn = op && ops[op.op];
			if (fn) {
				try { fn(op); } catch (err) { report(err); }
			}
		}
	});
	emit("_batch");
}

export function setStyle(id, css) {
	let el = document.getElementById(id);
	if (!el) {
		el = document.createElement("style");
		el.id = id;
		document.head.appendChild(el);
	}
	el.textContent = typeof css === "string" ? css : "";
}

let styleCount = 0;
function addStyle(css) {
	setStyle("plib-app-" + ++styleCount, css);
}

function connect(init) {
	init = init || {};
	env.app = String(init.app || "");
	env.view = Number(init.view) || 0;
	env.lang = String(init.lang || "en");
	env.motion = init.motion !== false;
	document.documentElement.lang = env.lang;
	document.documentElement.classList.toggle("pl-reduce-motion", !env.motion);
	i18n.load(env.lang, init.phrases || {});
	batch(() => {
		const state = init.state || {};
		for (const key of Object.keys(state)) store.set(key, state[key]);
	});
	connected = true;
	const target = native();
	if (target) {
		while (queue.length) target.send(JSON.stringify(queue.shift()));
	} else if (env.dev) {
		while (queue.length) devAnswer(queue.shift());
	}
	post("_ready", { ua: navigator.userAgent });
	if (mountFn) mountFn();
}

export function mount(render) {
	mountFn = render;
	if (connected) render();
}

export function isConnected() {
	return connected;
}

export function report(err) {
	if (errorBudget <= 0) return;
	errorBudget--;
	const text = err && err.stack ? String(err.stack) : String(err);
	console.error(text);
	post("_error", { text: text.slice(0, 600) });
}

window.addEventListener("error", (e) => report(e.error || e.message));
window.addEventListener("unhandledrejection", (e) => report(e.reason));

// Screens drawn in the world have no real mouse: Lua sends where the player aims and E presses.
const HOVERABLE = "button, a, [role=tab], [role=option], li, .pl-tr, .pl-toggle, .pl-check";
let hovered = null;
function pointer(x, y, kind) {
	const el = kind === "leave" ? null : document.elementFromPoint(x, y);
	const target = el && el.closest(HOVERABLE);
	if (target !== hovered) {
		if (hovered) hovered.classList.remove("pl-hover");
		if (target) target.classList.add("pl-hover");
		hovered = target;
	}
	if (!el) return;
	const init = { bubbles: true, cancelable: true, clientX: x, clientY: y, view: window, button: 0 };
	if (kind === "move") {
		el.dispatchEvent(new MouseEvent("mousemove", init));
	} else if (kind === "click") {
		el.dispatchEvent(new MouseEvent("mousedown", init));
		const focusable = el.closest("button, input, textarea, [tabindex]");
		if (focusable) focusable.focus();
		el.dispatchEvent(new MouseEvent("mouseup", init));
		el.dispatchEvent(new MouseEvent("click", init));
	}
}

window.__plib = { recv, connect, addStyle, pointer };

export function devConnect(init) {
	env.dev = true;
	connect(init);
}
