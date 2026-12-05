import "./style.css";
import * as preact from "preact";
import * as hooks from "preact/hooks";
import * as jsx from "preact/jsx-runtime";
import * as signals from "@preact/signals";
import { send, request, on, mount as onMount, env, report, isConnected, setStyle, devConnect, devHandlers } from "./bridge.js";
import { store, useStore } from "./store.js";
import { t, useT, i18n, formatNumber } from "./i18n.js";
import { registerPortal, schedulePortals } from "./portals.js";
import * as basic from "./components/basic.jsx";
import * as forms from "./components/forms.jsx";
import * as lists from "./components/lists.jsx";
import * as charts from "./components/charts.jsx";
import * as palette from "./components/palette.jsx";

const UNSAFE_URL = /^\s*(javascript|vbscript|data\s*:\s*text\/html)/i;
const URL_PROPS = ["href", "src", "action", "formAction", "formaction", "xlinkHref", "xlink:href", "poster", "background"];

const previousVnode = preact.options.vnode;
preact.options.vnode = (vnode) => {
	const props = vnode.props;
	if (props && typeof vnode.type === "string") {
		if (props.dangerouslySetInnerHTML !== undefined) delete props.dangerouslySetInnerHTML; // p_lib-lint-allow
		if (props.srcdoc !== undefined) delete props.srcdoc;
		for (const name of URL_PROPS) {
			const value = props[name];
			if (typeof value === "string" && UNSAFE_URL.test(value.replace(/[\u0000-\u001f]/g, ""))) delete props[name];
		}
		for (const name in props) {
			if (name.length > 2 && name[0] === "o" && name[1] === "n" && typeof props[name] === "string") delete props[name];
		}
	}
	if (previousVnode) previousVnode(vnode);
};

const previousCatch = preact.options.__e;
preact.options.__e = (err, vnode, oldVNode, info) => {
	report(err);
	if (previousCatch) previousCatch(err, vnode, oldVNode, info);
};

function mount(Component, props) {
	onMount(() => {
		const root = document.getElementById("app");
		preact.render(preact.h(Component, props || {}), root);
	});
}

function useEvent(name, fn) {
	const ref = hooks.useRef(fn);
	ref.current = fn;
	hooks.useEffect(() => on(name, (data) => ref.current(data)), [name]);
}

function useRequest(type) {
	const [state, setState] = hooks.useState({ loading: false, error: null, data: undefined });
	const run = hooks.useCallback((data) => {
		setState((s) => ({ loading: true, error: null, data: s.data }));
		return request(type, data).then(
			(result) => { setState({ loading: false, error: null, data: result }); return result; },
			(err) => { setState((s) => ({ loading: false, error: err.message, data: s.data })); throw err; }
		);
	}, [type]);
	return [run, state];
}

const web = Object.assign(
	{
		version: "1.0.0",
		send, request, on, mount, env, report, isConnected, setStyle, devConnect, devHandlers,
		store, useStore, t, useT, i18n, formatNumber, useEvent, useRequest,
		registerPortal, schedulePortals,
	},
	basic, forms, lists, charts, palette
);

window.PLib = { preact, hooks, jsx, signals, web };
