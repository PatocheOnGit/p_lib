import { signal } from "@preact/signals";

const version = signal(0);
let phrases = {};
let lang = "en";
let rules = null;

function plural(n) {
	if (!rules) {
		try { rules = new Intl.PluralRules(lang); } catch (e) { rules = new Intl.PluralRules("en"); }
	}
	return rules.select(n);
}

function format(text, args) {
	if (!args) return text;
	return text.replace(/\{([\w.]+)\}/g, (all, name) => (args[name] === undefined || args[name] === null ? all : String(args[name])));
}

export const i18n = {
	load(code, table) {
		lang = code || "en";
		rules = null;
		phrases = table && typeof table === "object" ? table : {};
		version.value++;
	},
	has(key) {
		return phrases[key] !== undefined;
	},
	language() {
		return lang;
	},
};

export function t(key, args) {
	version.value;
	let phrase = phrases[key];
	if (phrase === undefined) return key;
	if (typeof phrase === "object") {
		const n = args ? (args.n !== undefined ? args.n : args.count) : 0;
		phrase = phrase[plural(Number(n) || 0)] || phrase.other || key;
	}
	return format(String(phrase), args);
}

export function useT(namespace) {
	const prefix = namespace ? namespace + "." : "";
	return (key, args) => t(prefix + key, args);
}

export function formatNumber(n, options) {
	try { return new Intl.NumberFormat(lang, options).format(n); } catch (e) { return String(n); }
}
