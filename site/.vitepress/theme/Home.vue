<script setup lang="ts">
import { computed } from "vue";
import { withBase } from "vitepress";
import { messages, PREFIX, type Lang } from "../i18n";

const props = defineProps<{ lang?: Lang }>();

const WORKSHOP = {
	p_lib: "https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983",
	lab: "https://steamcommunity.com/sharedfiles/filedetails/?id=3851393586",
	p_chat: "https://steamcommunity.com/sharedfiles/filedetails/?id=3851692689",
};
const REPO = "https://github.com/PatocheOnGit/p_lib";

const ITEMS = [
	{ key: "p_lib", name: "p_lib", image: "/workshop/p_lib.png", link: WORKSHOP.p_lib },
	{ key: "lab", name: "p_lib Lab", image: "/workshop/p_lib_lab.png", link: WORKSHOP.lab },
] as const;
const STATS = [["24", "components"], ["10", "modules"], ["71", "tests"], ["MIT", "license"]] as const;
const FEATURES = ["loader", "security", "settings", "nativeUi", "webUi", "gameplay"] as const;
const PATH = [["install", "/guide/install"], ["first", "/guide/first-addon"], ["concepts", "/guide/concepts"], ["api", "/api/"]] as const;

const lang = computed<Lang>(() => (props.lang && props.lang in messages ? props.lang : "en"));
const t = computed(() => messages[lang.value].home);
const prefix = computed(() => PREFIX[lang.value]);
const FULL: Lang[] = ["en", "fr"];
const link = (path: string) => withBase((FULL.includes(lang.value) || path.startsWith("/guide/") ? prefix.value : "") + path);

const CODE = `-- lua/p_lib_addons/shop.lua
return {
    id = "shop", version = "1.0.0",
    requires = { p_lib = "^1.0" },
    uses = { "ui", "items" },
    root = "shop/",
    files = { "sh_shop.lua", "sv_shop.lua", "cl_shop.lua" },
}

-- lua/shop/sh_shop.lua
local A = PLib.Get("shop")
A.Config.Define("price", { type = "int", default = 50, min = 0, replicated = true })
A.Net.Register("buy", { dir = "toServer", privilege = "use",
    rate = { 3, 1 }, fields = { { "item", "str", 32 } } })`;
</script>

<template>
	<div class="plh">
		<section class="plh-hero">
			<div class="plh-hero__text">
				<p class="plh-eyebrow">{{ t.eyebrow }}</p>
				<h1 class="plh-title"><span>p</span><span class="plh-underscore">_</span><span>lib</span></h1>
				<p class="plh-headline">{{ t.headline }}</p>
				<p class="plh-lead">{{ t.lead }}</p>
				<div class="plh-actions">
					<a class="plh-btn plh-btn--brand" :href="link('/guide/first-addon')">{{ t.actions.start }}</a>
					<a class="plh-btn" :href="link('/api/')">{{ t.actions.api }}</a>
					<a class="plh-btn plh-btn--ghost" :href="WORKSHOP.p_lib" target="_blank" rel="noopener">{{ t.actions.subscribe }} ↗</a>
				</div>
			</div>
			<pre class="plh-code"><code>{{ CODE }}</code></pre>
		</section>

		<section class="plh-stats">
			<div v-for="s in STATS" :key="s[1]" class="plh-stat"><strong>{{ s[0] }}</strong><span>{{ t.stats[s[1]] }}</span></div>
		</section>

		<section class="plh-section">
			<h2>{{ t.workshop.title }}</h2>
			<p class="plh-section__lead">{{ t.workshop.lead }}</p>
			<div class="plh-cards">
				<a v-for="item in ITEMS" :key="item.key" class="plh-card" :href="item.link" target="_blank" rel="noopener">
					<img :src="withBase(item.image)" :alt="item.name" width="96" height="96" loading="lazy" />
					<div>
						<h3>{{ item.name }}</h3>
						<p>{{ t.workshop[item.key] }}</p>
						<span class="plh-card__cta">{{ t.actions.subscribe }} ↗</span>
					</div>
				</a>
			</div>
		</section>

		<section class="plh-section">
			<h2>{{ t.built.title }}</h2>
			<a class="plh-showcase" :href="WORKSHOP.p_chat" target="_blank" rel="noopener">
				<img :src="withBase('/workshop/p_chat.png')" alt="p_chat" width="180" height="180" loading="lazy" />
				<div>
					<span class="plh-badge">{{ t.built.badge }}</span>
					<h3>p_chat</h3>
					<p>{{ t.built.p_chat }}</p>
					<span class="plh-card__cta">{{ t.actions.open }} ↗</span>
				</div>
			</a>
		</section>

		<section class="plh-section">
			<h2>{{ t.features.title }}</h2>
			<div class="plh-grid">
				<div v-for="key in FEATURES" :key="key" class="plh-feature">
					<span class="plh-feature__icon">
						<svg viewBox="0 0 24 24" aria-hidden="true">
							<g v-if="key === 'loader'"><path d="M12 3 3 7.5l9 4.5 9-4.5L12 3z" /><path d="m3 12 9 4.5 9-4.5" /><path d="m3 16.5 9 4.5 9-4.5" /></g>
							<g v-else-if="key === 'security'"><path d="M12 3 4.5 6v5.5c0 4.6 3.2 8.4 7.5 9.5 4.3-1.1 7.5-4.9 7.5-9.5V6L12 3z" /><path d="m8.5 12 2.5 2.5 4.5-5" /></g>
							<g v-else-if="key === 'settings'"><path d="M4 7h10M18 7h2M4 17h4M12 17h8" /><circle cx="16" cy="7" r="2" /><circle cx="10" cy="17" r="2" /></g>
							<g v-else-if="key === 'nativeUi'"><rect x="3" y="4.5" width="18" height="15" rx="2.5" /><path d="M3 9h18" /><path d="M7 13.5h6M7 16h4" /></g>
							<g v-else-if="key === 'webUi'"><path d="m8.5 7.5-5 4.5 5 4.5M15.5 7.5l5 4.5-5 4.5M13.5 5l-3 14" /></g>
							<g v-else><rect x="2.5" y="7" width="19" height="11" rx="5.5" /><path d="M7.5 10.5v4M5.5 12.5h4" /><circle cx="16" cy="11" r="1" /><circle cx="18" cy="13.5" r="1" /></g>
						</svg>
					</span>
					<h3>{{ t.features.items[key].title }}</h3>
					<p>{{ t.features.items[key].text }}</p>
				</div>
			</div>
		</section>

		<section class="plh-section">
			<h2>{{ t.path.title }}</h2>
			<ol class="plh-path">
				<li v-for="(step, i) in PATH" :key="step[0]">
					<a :href="link(step[1])"><span class="plh-path__n">{{ String(i + 1).padStart(2, "0") }}</span><strong>{{ t.path.items[step[0]].title }}</strong><span>{{ t.path.items[step[0]].text }}</span></a>
				</li>
			</ol>
		</section>

		<footer class="plh-foot">
			<a :href="REPO" target="_blank" rel="noopener">{{ t.actions.github }} ↗</a>
			<a :href="withBase('/llms.txt')">llms.txt</a>
		</footer>
	</div>
</template>
