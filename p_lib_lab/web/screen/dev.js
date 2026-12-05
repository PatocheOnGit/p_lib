// Fake data for the screen app on the dev page. Never shipped.
import { store, devHandlers } from "@p_lib/web";

const fps = [];
let presses = 0;
setInterval(() => {
	fps.push(50 + Math.floor(Math.random() * 20));
	if (fps.length > 30) fps.shift();
	store.set("fps", fps.slice());
	store.set("time", new Date().toLocaleTimeString());
	store.set("players", 3);
	store.set("map", "gm_dev");
}, 1000);

devHandlers.press = () => ({ count: ++presses });
