import { useState, useMemo, useEffect } from "preact/hooks";
import {
	mount, useStore, useT, t, i18n, send, request, useRequest, env, formatNumber,
	Tabs, Card, Stack, Grid, Button, Badge, Text, Progress, Spinner, Toggle, Checkbox, Slider,
	TextField, Select, Modal, Table, Avatar, Model, SpawnIcon, Tooltip, Icon, Empty, Chart, Donut, Sparkline, CommandPalette, useHotkey,
} from "@p_lib/web";
import "./style.css";

const T = useT("p_lib_lab.web");

function Stat({ label, value }) {
	return (
		<div class="lab-stat">
			<Text tone="muted" size="sm">{label}</Text>
			<Text size="xl" weight="semibold">{value}</Text>
		</div>
	);
}

function median(list) {
	const sorted = list.slice().sort((a, b) => a - b);
	return sorted.length ? sorted[Math.floor(sorted.length / 2)] : 0;
}

function Overview() {
	const players = useStore("players", []);
	const [ping, setPing] = useState(null);
	const [busy, setBusy] = useState(false);
	const measure = async () => {
		setBusy(true);
		const samples = [];
		for (let i = 0; i < 20; i++) {
			const started = performance.now();
			await request("ping");
			samples.push(performance.now() - started);
		}
		setPing({ median: median(samples).toFixed(1), max: Math.max(...samples).toFixed(1) });
		setBusy(false);
	};
	return (
		<Stack gap={3}>
			<Grid min={10}>
				<Stat label={T("time")} value={useStore("server.time", "--")} />
				<Stat label={T("fps")} value={useStore("server.fps", 0)} />
				<Stat label={T("map")} value={useStore("server.map", "?")} />
				<Stat label={T("lua_memory")} value={formatNumber(useStore("server.lua", 0)) + " KB"} />
			</Grid>
			<Stack dir="row" gap={3} wrap>
				<Card title={T("bridge")} icon="refresh" class="lab-grow">
					<Stack gap={2}>
						<Text tone="muted">{T("bridge_help")}</Text>
						<Stack dir="row" gap={2} align="center">
							<Button icon="stats" loading={busy} onClick={measure}>{T("measure")}</Button>
							{ping && <Text>{T("bridge_result", ping)}</Text>}
						</Stack>
						<Text tone="muted" size="xs">{T("view", { app: env.app, view: env.view, lang: env.lang })}</Text>
					</Stack>
				</Card>
				<Card title={t("p_lib_lab.lab.players", { n: players.length })} icon="users" class="lab-grow">
					<div class="lab-players">
						{players.length === 0 && <Empty icon="users">{T("nobody")}</Empty>}
						{players.map((p) => (
							<div class="lab-player" key={p.name}>
								{p.bot ? <Icon name="wrench" size={32} /> : <Avatar steamid={p.sid} size={32} round />}
								<Stack gap={0} grow>
									<Text weight="medium">{p.name}</Text>
									<Text size="xs" tone="muted"><span style={{ color: p.color }}>{p.team}</span></Text>
								</Stack>
								<Badge tone={p.ping > 150 ? "warning" : "neutral"}>{p.ping} ms</Badge>
							</div>
						))}
					</div>
				</Card>
			</Stack>
		</Stack>
	);
}

function validate(form) {
	const errors = {};
	const name = form.name.trim();
	if ([...name].length < 3) errors.name = T("error_name");
	else if (/\d/.test(name)) errors.name = T("error_digits");
	if (form.age < 13) errors.age = T("error_age");
	return errors;
}

function Forms() {
	const colors = useStore("colors", []);
	const [form, setForm] = useState({ name: "", age: 18, color: colors[0] || "blue", news: false });
	const [skipLocal, setSkipLocal] = useState(false);
	const [save, state] = useRequest("profile.save");
	const [touched, setTouched] = useState(false);
	const errors = touched && !skipLocal ? validate(form) : {};
	const set = (key) => (value) => setForm(Object.assign({}, form, { [key]: value }));
	const submit = () => {
		setTouched(true);
		if (!skipLocal && Object.keys(validate(form)).length) return;
		save(form).catch(() => {});
	};
	return (
		<Stack dir="row" gap={3} wrap align="flex-start">
			<Card title={T("profile")} icon="user" class="lab-form">
				<Stack gap={3}>
					<TextField label={T("name")} value={form.name} onInput={set("name")} onEnter={submit} error={errors.name} maxLength={24} hint={T("name_hint")} icon="edit" />
					<Slider label={T("age")} value={form.age} min={0} max={120} onChange={set("age")} />
					{errors.age && <Text tone="danger" size="xs">{errors.age}</Text>}
					<Select label={T("color")} value={form.color} onChange={set("color")} options={colors.map((c) => ({ value: c, label: T("colors." + c) })).concat([{ value: "pink", label: T("colors.pink") }])} />
					<Toggle label={T("news")} checked={form.news} onChange={set("news")} />
					<Checkbox label={T("skip_local")} checked={skipLocal} onChange={setSkipLocal} />
					<Stack dir="row" gap={2} align="center">
						<Button icon="check" loading={state.loading} onClick={submit}>{T("save")}</Button>
						{state.error && <Text tone="danger">{t(state.error)}</Text>}
						{state.data && !state.error && <Badge tone="success">{T("saved", { n: state.data.saved })}</Badge>}
					</Stack>
				</Stack>
			</Card>
			<Card title={T("how")} icon="info" class="lab-grow">
				<Text tone="muted">{T("how_text")}</Text>
			</Card>
		</Stack>
	);
}

function Components() {
	const [progress, setProgress] = useState(40);
	const [modal, setModal] = useState(false);
	const [note, setNote] = useState("");
	const themes = useStore("themes", []);
	const [theme, setTheme] = useState(themes[0]);
	return (
		<Grid min={18}>
			<Card title={T("buttons")} icon="star">
				<Stack dir="row" gap={2} wrap>
					<Button>{T("primary")}</Button>
					<Button variant="secondary">{T("secondary")}</Button>
					<Button variant="ghost">{T("ghost")}</Button>
					<Button variant="danger" icon="trash">{T("danger")}</Button>
					<Button variant="success" icon="check" size="sm">{T("small")}</Button>
					<Button variant="secondary" icon="settings" title={T("icon_only")} />
					<Button loading>{T("loading")}</Button>
					<Button disabled>{T("disabled")}</Button>
				</Stack>
			</Card>
			<Card title={T("feedback")} icon="bell">
				<Stack gap={2}>
					<Stack dir="row" gap={2} wrap>
						{["neutral", "primary", "success", "warning", "danger", "info"].map((tone) => <Badge key={tone} tone={tone}>{T("tones." + tone)}</Badge>)}
					</Stack>
					<Slider label={T("progress")} value={progress} onChange={setProgress} format={(v) => v + " %"} />
					<Progress value={progress} max={100} />
					<Progress indeterminate tone="info" />
					<Stack dir="row" gap={3} align="center">
						<Spinner size={20} />
						<Tooltip text={T("tooltip")}><Icon name="question" size={20} /></Tooltip>
					</Stack>
				</Stack>
			</Card>
			<Card title={T("dialogs")} icon="chat">
				<Stack gap={2}>
					<Button variant="secondary" icon="document" onClick={() => setModal(true)}>{T("open_modal")}</Button>
					<TextField label={T("notify")} value={note} onInput={setNote} maxLength={120} onEnter={() => note && send("notify", note)} />
					<Button variant="secondary" icon="bell" disabled={!note} onClick={() => send("notify", note)}>{T("send_notify")}</Button>
				</Stack>
			</Card>
			<Card title={T("theme")} icon="palette">
				<Stack gap={2}>
					<Select value={theme} options={themes.map((id) => ({ value: id, label: i18n.has("p_lib.ui.themes." + id) ? t("p_lib.ui.themes." + id) : id }))} onChange={(id) => { setTheme(id); request("theme.set", id); }} />
					<Text tone="muted" size="sm">{T("theme_help")}</Text>
				</Stack>
			</Card>
			<Modal open={modal} title={T("modal_title")} onClose={() => setModal(false)}
				actions={[<Button key="c" variant="ghost" onClick={() => setModal(false)}>{t("p_lib.ui.cancel")}</Button>, <Button key="o" onClick={() => setModal(false)}>{t("p_lib.ui.ok")}</Button>]}>
				<Text>{T("modal_text")}</Text>
			</Modal>
		</Grid>
	);
}

function Rows() {
	const rows = useStore("rows", []);
	const [filter, setFilter] = useState("");
	const [count, setCount] = useState("2000");
	const [reload, state] = useRequest("rows.reload");
	const [renderMs, setRenderMs] = useState(null);
	const shown = useMemo(() => {
		const f = filter.trim().toLowerCase();
		return f ? rows.filter((r) => r.name.includes(f)) : rows;
	}, [rows, filter]);
	useEffect(() => {
		if (state.data && rows.length) {
			const started = performance.now();
			requestAnimationFrame(() => setRenderMs((performance.now() - started).toFixed(1)));
		}
	}, [rows]);
	const columns = [
		{ key: "id", label: "#", width: 4.5, align: "right" },
		{ key: "name", label: T("col_name") },
		{ key: "score", label: T("col_score"), align: "right", render: (r) => formatNumber(r.score) },
		{ key: "ratio", label: T("col_ratio"), align: "right", render: (r) => r.ratio.toFixed(1) + " %" },
		{ key: "online", label: T("col_online"), width: 7, align: "center", render: (r) => <Badge tone={r.online ? "success" : "neutral"}>{r.online ? T("yes") : T("no")}</Badge> },
	];
	return (
		<Stack gap={2} grow>
			<Stack dir="row" gap={2} align="flex-end" wrap>
				<div class="lab-search"><TextField icon="search" placeholder={t("p_lib.ui.search")} value={filter} onInput={setFilter} /></div>
				<Select value={count} onChange={setCount} options={["100", "2000", "10000", "20000"].map((v) => ({ value: v, label: T("rows_count", { n: Number(v) }) }))} />
				<Button variant="secondary" icon="refresh" loading={state.loading} onClick={() => reload({ count: Number(count), seed: Math.floor(Math.random() * 1e6) })}>{T("reload")}</Button>
				{state.data && <Text tone="muted" size="sm">{T("rows_timing", { lua: state.data.luaMs, render: renderMs || "…" })}</Text>}
			</Stack>
			<Table columns={columns} rows={shown} rowKey={(r) => r.id} empty={T("no_rows")} />
			<Text tone="muted" size="xs">{T("rows_shown", { n: shown.length, total: rows.length })}</Text>
		</Stack>
	);
}

function Portals() {
	const models = useStore("models", []);
	const [spin, setSpin] = useState(true);
	return (
		<Stack gap={3} grow>
			<Stack dir="row" gap={3} align="center">
				<Toggle label={T("spin")} checked={spin} onChange={setSpin} />
				<Text tone="muted" size="sm">{T("portals_help")}</Text>
			</Stack>
			<div class="lab-portals">
				<Grid min={11}>
					{models.map((m) => (
						<Card key={m} padded={false}>
							<Stack align="center" pad={2} gap={1}>
								<Model model={m} spin={spin} width={150} height={150} />
								<Text size="xs" tone="muted" class="lab-ellipsis">{m.split("/").pop()}</Text>
							</Stack>
						</Card>
					))}
				</Grid>
				<Stack dir="row" gap={2} wrap pad={2}>
					{models.map((m) => <SpawnIcon key={m} model={m} size={64} />)}
				</Stack>
			</div>
		</Stack>
	);
}

function Language() {
	const [n, setN] = useState(1);
	const now = useMemo(() => new Date(), []);
	let date = "";
	try { date = new Intl.DateTimeFormat(env.lang, { dateStyle: "full", timeStyle: "short" }).format(now); } catch (e) { date = now.toString(); }
	return (
		<Grid min={20}>
			<Card title={T("plurals")} icon="chat">
				<Stack gap={2}>
					<Slider label="n" value={n} min={0} max={30} onChange={setN} />
					<Text size="lg">{t("p_lib_lab.lab.players", { n })}</Text>
					<Text tone="muted" size="sm">{t("p_lib.time.long.minutes", { n })}</Text>
				</Stack>
			</Card>
			<Card title={T("formats")} icon="clock">
				<Stack gap={1}>
					<Text>{formatNumber(1234567.891)}</Text>
					<Text>{formatNumber(0.256, { style: "percent" })}</Text>
					<Text>{date}</Text>
					<Text tone="muted" size="sm">{T("language", { lang: env.lang })}</Text>
				</Stack>
			</Card>
			<Card title={T("missing")} icon="warning">
				<Stack gap={2}>
					<Text tone="muted" size="sm">{T("missing_text")}</Text>
					<code class="lab-code">{t("p_lib_lab.web.this_key_does_not_exist")}</code>
				</Stack>
			</Card>
		</Grid>
	);
}

function Inventory() {
	const inv = useStore("inventory", { ready: false, items: [], slots: 0, weight: 0, maxWeight: 0 });
	const shop = useStore("shop", []);
	const [balance, setBalance] = useState(null);
	const [error, setError] = useState(null);
	const [busy, setBusy] = useState(null);
	const refresh = () => request("shop.balance").then(setBalance, () => {});
	useEffect(() => { refresh(); }, []);
	const run = (key, promise) => {
		setBusy(key);
		setError(null);
		return promise.then((r) => { if (r && r.text) setBalance(r); }, (e) => setError(t(e.message))).finally(() => setBusy(null));
	};
	const columns = [
		{ key: "icon", label: "", width: 3, sortable: false, render: (r) => <Icon name={r.icon} size={20} /> },
		{ key: "name", label: T("item_name"), render: (r) => <span>{r.name}{r.data && r.data.quality ? " " + "★".repeat(r.data.quality) : ""}</span> },
		{ key: "count", label: T("item_count"), width: 6, align: "right", render: (r) => r.count + " / " + r.stack },
		{ key: "weight", label: T("item_weight"), width: 6, align: "right", value: (r) => r.weight * r.count, render: (r) => formatNumber(r.weight * r.count) },
		{ key: "actions", label: "", width: 11, sortable: false, align: "right", render: (r) => (
			<Stack dir="row" gap={1}>
				{r.usable && <Button size="sm" variant="secondary" loading={busy === "use" + r.slot} onClick={(e) => { e.stopPropagation(); run("use" + r.slot, request("items.use", r.slot)); }}>{T("use")}</Button>}
				<Button size="sm" variant="ghost" icon="trash" title={T("destroy")} onClick={(e) => { e.stopPropagation(); run("destroy" + r.slot, request("items.destroy", r.slot)); }} />
			</Stack>
		) },
	];
	return (
		<Stack dir="row" gap={3} wrap align="flex-start" grow>
			<Card title={T("inventory")} icon="briefcase" class="lab-inventory">
				<Stack gap={2}>
					<Stack dir="row" gap={2} align="center" wrap>
						<Badge tone="info">{T("slots", { used: inv.items.length, total: inv.slots })}</Badge>
						<Text tone="muted" size="sm">{T("weight", { weight: formatNumber(inv.weight), max: inv.maxWeight > 0 ? formatNumber(inv.maxWeight) : "∞" })}</Text>
					</Stack>
					{inv.maxWeight > 0 && <Progress value={inv.weight} max={inv.maxWeight} tone={inv.weight / inv.maxWeight > 0.85 ? "warning" : "primary"} />}
					<div class="lab-table-box">
						<Table columns={columns} rows={inv.items} rowKey={(r) => r.slot} empty={inv.ready ? T("empty_inventory") : T("loading_inventory")} />
					</div>
				</Stack>
			</Card>
			<Card title={T("shop")} icon="money" class="lab-grow" actions={balance && <Badge tone="success">{balance.text}</Badge>}>
				<Stack gap={2}>
					{shop.map((s) => (
						<div class="lab-shop-row" key={s.id}>
							<Icon name={s.icon} size={24} />
							<Stack gap={0} grow>
								<Text weight="medium">{s.name}</Text>
								<Text size="xs" tone="muted">{T("shop_line", { price: s.priceText, stack: s.stack, weight: formatNumber(s.weight) })}</Text>
							</Stack>
							<Button size="sm" icon="plus" loading={busy === "buy" + s.id} onClick={() => run("buy" + s.id, request("shop.buy", { item: s.id, count: 1 }))}>{T("buy")}</Button>
						</div>
					))}
					{error && <Text tone="danger">{error}</Text>}
					{balance && <Text tone="muted" size="xs">{T("provider", { id: balance.provider })}</Text>}
				</Stack>
			</Card>
		</Stack>
	);
}

function Dashboard() {
	const fps = useStore("server.fpsHistory", []);
	const inv = useStore("inventory", { items: [] });
	const players = useStore("players", []);
	const byItem = {};
	for (const it of inv.items) byItem[it.name] = (byItem[it.name] || 0) + it.count;
	const slices = Object.keys(byItem).map((name) => ({ label: name, value: byItem[name] }));
	const labels = fps.map((_, i) => (i % 10 === 0 ? "-" + (fps.length - i) + "s" : ""));
	return (
		<Grid min={22}>
			<Card title={T("fps_chart")} icon="stats">
				<Chart kind="area" series={[{ name: "FPS", values: fps }]} labels={labels} height={11} />
			</Card>
			<Card title={T("ping_chart")} icon="users">
				<Chart kind="bar" series={[{ name: T("ping"), values: players.map((p) => p.ping), tone: "info" }]} labels={players.map((p) => p.name)} height={11} />
			</Card>
			<Card title={T("inventory_chart")} icon="briefcase">
				{slices.length ? <Donut slices={slices} /> : <Empty icon="briefcase">{T("empty_inventory")}</Empty>}
			</Card>
			<Card title={T("sparklines")} icon="refresh">
				<Stack gap={2}>
					<Sparkline values={fps} />
					<Sparkline values={fps.map((v) => 1000 / Math.max(1, v))} tone="warning" />
					<Text tone="muted" size="xs">{T("sparklines_help")}</Text>
				</Stack>
			</Card>
		</Grid>
	);
}

const PAGES = { overview: Overview, dashboard: Dashboard, inventory: Inventory, forms: Forms, components: Components, table: Rows, portals: Portals, language: Language };
const ICONS = { overview: "stats", dashboard: "stats", inventory: "briefcase", forms: "edit", components: "star", table: "document", portals: "camera", language: "chat" };

function paletteItems(setTab) {
	const items = Object.keys(PAGES).map((id) => ({ id: "tab:" + id, label: T("go_to", { page: T("tab." + id) }), icon: ICONS[id], run: () => setTab(id) }));
	for (const theme of useStore("themes", [])) {
		const name = i18n.has("p_lib.ui.themes." + theme) ? t("p_lib.ui.themes." + theme) : theme;
		items.push({ id: "theme:" + theme, label: T("theme_to", { theme: name }), icon: "palette", run: () => request("theme.set", theme) });
	}
	for (const s of useStore("shop", [])) items.push({ id: "buy:" + s.id, label: T("buy_one", { item: s.name }), hint: s.priceText, icon: s.icon, run: () => request("shop.buy", { item: s.id, count: 1 }) });
	for (const command of ["gallery", "gallery_charts", "demo_integrations", "demo_data"]) {
		items.push({ id: "cmd:" + command, label: "p_lib_lab " + command, hint: T("console_command"), icon: "chat", run: () => send("command", command) });
	}
	items.push({ id: "close", label: T("close_window"), icon: "close", run: () => send("close") });
	return items;
}

function App() {
	const [tab, setTab] = useState("overview");
	const [palette, setPalette] = useState(false);
	useHotkey("ctrl+k", () => setPalette((v) => !v));
	const items = paletteItems(setTab);
	const Page = PAGES[tab];
	return (
		<div class="lab-root">
			<div class="lab-top">
				<Tabs value={tab} onChange={setTab} tabs={Object.keys(PAGES).map((id) => ({ id, label: T("tab." + id), icon: ICONS[id] }))} />
				<Button variant="ghost" size="sm" icon="search" title={T("palette")} onClick={() => setPalette(true)}>Ctrl K</Button>
			</div>
			<div class="lab-page"><Page /></div>
			<CommandPalette open={palette} items={items} placeholder={t("p_lib.ui.palette_placeholder")} onClose={() => setPalette(false)} onRun={(item) => item.run()} />
		</div>
	);
}

mount(App);
