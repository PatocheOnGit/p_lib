// Fake server data for the dev page (node web/build.mjs --watch --serve 5173). Never shipped.
import { store, devHandlers } from "@p_lib/web";

const WORDS = ["alpha", "bravo", "charlie", "delta", "echo", "foxtrot", "golf", "hotel"];

function rows(count, seed) {
	let s = seed || 7;
	const rnd = () => ((s = (s * 1103515245 + 12345) % 2147483648) / 2147483648);
	const out = [];
	for (let i = 1; i <= count; i++) {
		out.push({ id: i, name: WORDS[Math.floor(rnd() * WORDS.length)] + "-" + (100 + Math.floor(rnd() * 900)), score: Math.floor(rnd() * 100000), ratio: Math.floor(rnd() * 1000) / 10, online: rnd() < 0.4 });
	}
	return out;
}

store.set("models", ["models/props_c17/oildrum001.mdl", "models/props_junk/watermelon01.mdl", "models/props_lab/huladoll.mdl"]);
store.set("themes", ["dark", "light", "contrast"]);
store.set("colors", ["blue", "green", "orange", "violet"]);
store.set("rows", rows(2000));
const inventory = { ready: true, slots: 24, maxWeight: 50, weight: 3.5, items: [
	{ slot: 1, id: "p_lib_lab.apple", count: 3, name: "Apples", icon: "heart", usable: true, stack: 10, weight: 0.5 },
	{ slot: 2, id: "p_lib_lab.key", count: 1, name: "Lab key", icon: "lock", usable: false, stack: 1, weight: 0 },
	{ slot: 3, id: "p_lib_lab.gem", count: 2, name: "Gems", icon: "star", usable: false, stack: 5, weight: 0.1, data: { quality: 4 } },
] };
store.set("inventory", inventory);
store.set("shop", [
	{ id: "apple", name: "Apple", icon: "heart", price: 5, priceText: "5 Lab$", stack: 10, weight: 0.5 },
	{ id: "medkit", name: "Medkit", icon: "medkit", price: 40, priceText: "40 Lab$", stack: 3, weight: 2 },
	{ id: "gem", name: "Gem", icon: "star", price: 120, priceText: "120 Lab$", stack: 5, weight: 0.1 },
]);
let balance = 250;
const fpsHistory = [];
store.set("players", [
	{ sid: "76561198000000001", name: "Dev player", ping: 24, team: "Citizen", color: "#4f8cff", bot: false },
	{ sid: "", name: "Bot01", ping: 0, team: "Citizen", color: "#4f8cff", bot: true },
]);

setInterval(() => {
	store.set("server.time", new Date().toLocaleTimeString());
	store.set("server.fps", 60 + Math.floor(Math.random() * 10));
	store.set("server.map", "gm_dev");
	store.set("server.lua", 51234);
	fpsHistory.push(55 + Math.floor(Math.random() * 15));
	if (fpsHistory.length > 60) fpsHistory.shift();
	store.set("server.fpsHistory", fpsHistory.slice());
}, 1000);

devHandlers.ping = () => ({ at: performance.now() });
devHandlers["rows.reload"] = (d) => {
	store.set("rows", rows(d.count, d.seed));
	return { luaMs: 0 };
};
devHandlers["profile.save"] = (d) => {
	if (d.name.trim().length < 3) throw new Error("p_lib_lab.web.error_name");
	if (d.color === "pink") throw new Error("p_lib_lab.web.error_color");
	return { saved: 1 };
};
devHandlers["theme.set"] = () => true;
devHandlers.notify = (text) => console.log("notify", text);
devHandlers["shop.balance"] = () => ({ balance, text: balance + " Lab$", provider: "p_lib_lab.wallet (dev)" });
devHandlers["shop.buy"] = (d) => {
	const item = store.peek("shop").find((s) => s.id === d.item);
	if (!item) throw new Error("p_lib_lab.shop.unknown");
	if (balance < item.price * d.count) throw new Error("p_lib_lab.shop.no_money");
	balance -= item.price * d.count;
	return { balance, text: balance + " Lab$" };
};
devHandlers["items.use"] = (slot) => {
	const inv = store.peek("inventory");
	store.set("inventory", Object.assign({}, inv, { items: inv.items.map((i) => (i.slot === slot ? Object.assign({}, i, { count: i.count - 1 }) : i)).filter((i) => i.count > 0) }));
	return {};
};
devHandlers["items.destroy"] = (slot) => {
	const inv = store.peek("inventory");
	if (inv.items.find((i) => i.slot === slot && i.id === "p_lib_lab.key")) throw new Error("p_lib.items.refused");
	store.set("inventory", Object.assign({}, inv, { items: inv.items.filter((i) => i.slot !== slot) }));
	return {};
};
