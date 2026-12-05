import { useState } from "preact/hooks";
import { mount, useStore, useT, request, Button, Stack, Text, Badge, Sparkline } from "@p_lib/web";
import "./style.css";

const T = useT("p_lib_lab.screen");

function Screen() {
	const fps = useStore("fps", []);
	const [count, setCount] = useState(null);
	const [busy, setBusy] = useState(false);
	const press = () => {
		setBusy(true);
		request("press").then((r) => setCount(r.count), () => {}).finally(() => setBusy(false));
	};
	return (
		<div class="screen">
			<Stack dir="row" justify="space-between" align="center">
				<Text size="xl" weight="bold">{useStore("time", "--:--:--")}</Text>
				<Badge tone="info">{useStore("map", "")}</Badge>
			</Stack>
			<Stack dir="row" gap={3} align="center">
				<Text tone="muted">{T("players", { n: useStore("players", 0) })}</Text>
				<Text tone="muted">{T("fps", { n: fps.length ? fps[fps.length - 1] : 0 })}</Text>
			</Stack>
			<div class="screen-chart"><Sparkline values={fps} height={4} /></div>
			<Stack dir="row" gap={2} align="center">
				<Button size="lg" icon="star" loading={busy} onClick={press}>{T("press")}</Button>
				{count !== null && <Text size="lg">{T("pressed", { n: count })}</Text>}
			</Stack>
			<Text tone="muted" size="xs">{T("help")}</Text>
		</div>
	);
}

mount(Screen);
