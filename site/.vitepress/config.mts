import { existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { defineConfig, type DefaultTheme, type HeadConfig } from "vitepress";
import llmstxt from "vitepress-plugin-llms";
import { messages, PREFIX, LOCALES, type Lang } from "./i18n";

const SITE = "https://patocheongit.github.io/p_lib/";
const REPO = "https://github.com/PatocheOnGit/p_lib";
const NAME = "p_lib";

export const WORKSHOP = {
	p_lib: "https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983",
	lab: "https://steamcommunity.com/sharedfiles/filedetails/?id=3851393586",
	p_chat: "https://steamcommunity.com/sharedfiles/filedetails/?id=3851692689",
};

const TEXT = Object.fromEntries(LOCALES.map(({ lang }) => [lang, messages[lang].site])) as Record<Lang, typeof messages.en.site>;
const OTHERS = LOCALES.filter(({ lang }) => lang !== "en");
const SITE_DIR = fileURLToPath(new URL("..", import.meta.url));

function translated(lang: Lang, link: string): boolean {
	if (lang === "en") return true;
	const page = link.endsWith("/") ? link + "index" : link;
	return existsSync(SITE_DIR + lang + page + ".md");
}

function localLink(lang: Lang, link: string): string {
	return translated(lang, link) ? PREFIX[lang] + link : link;
}

const KEYWORDS = "Garry's Mod, GMod, GLua, Lua library, GMod addon, Garry's Mod addon development, DarkRP, Derma, DHTML, Preact, net library, gmod framework";

// Sidebar structure: group key (labels in i18n/<lang>/sidebar.json "groups") and page links (labels in "pages").
const GUIDE: [string, string[]][] = [
	["introduction", ["/guide/", "/guide/install", "/guide/first-addon", "/guide/concepts"]],
	["building", ["/guide/manifest", "/guide/context", "/guide/settings", "/guide/i18n", "/guide/networking", "/guide/storage", "/guide/commands", "/guide/world"]],
	["interfaces", ["/guide/native-ui", "/guide/web-ui", "/guide/charts-palette"]],
	["packs", ["/guide/packs", "/guide/items", "/guide/integrations", "/guide/bases", "/guide/screens", "/guide/http"]],
	["quality", ["/guide/testing", "/guide/security", "/guide/performance", "/guide/release"]],
];
const API: [string, string[]][] = [
	["api", ["/api/", "/api/kernel", "/api/toolkit", "/api/services", "/api/world", "/api/ui", "/api/web", "/api/packs", "/api/dev"]],
	["reference", ["/reference/settings", "/reference/commands", "/reference/hooks"]],
];
const EXAMPLES: [string, string[]][] = [
	["examples", ["/examples/", "/examples/hello", "/examples/shop", "/examples/zone-hud", "/examples/discord", "/examples/economy", "/examples/screen"]],
];

function groups(list: [string, string[]][], lang: Lang): DefaultTheme.SidebarItem[] {
	const labels = messages[lang].sidebar as { groups: Record<string, string>; pages: Record<string, string> };
	return list.map(([key, links]) => ({
		text: labels.groups[key],
		items: links.map((link) => ({ text: labels.pages[link] ?? link, link: localLink(lang, link) })),
	}));
}

function themeFor(lang: Lang): DefaultTheme.Config {
	const t = TEXT[lang];
	const prefix = PREFIX[lang];
	const ui = messages[lang].theme;
	return {
		nav: [
			{ text: t.nav.guide, link: localLink(lang, "/guide/"), activeMatch: "/guide/" },
			{ text: t.nav.api, link: localLink(lang, "/api/"), activeMatch: "/api/|/reference/" },
			{ text: t.nav.examples, link: localLink(lang, "/examples/"), activeMatch: "/examples/" },
			{ text: t.nav.workshop, items: [
				{ text: "p_lib", link: WORKSHOP.p_lib },
				{ text: "p_lib Lab", link: WORKSHOP.lab },
				{ text: t.nav.builtWith, items: [{ text: "p_chat", link: WORKSHOP.p_chat }] },
			] },
			{ text: "1.2.2", items: [{ text: t.nav.changelog, link: REPO + "/blob/main/CHANGELOG.md" }] },
		],
		sidebar: {
			[prefix + "/guide/"]: groups(GUIDE, lang),
			[prefix + "/api/"]: groups(API, lang),
			[prefix + "/reference/"]: groups(API, lang),
			[prefix + "/examples/"]: groups(EXAMPLES, lang),
		},
		editLink: { pattern: REPO + "/edit/main/site/:path", text: t.editLink },
		footer: { message: t.footer, copyright: "p_lib" },
		outline: { level: [2, 3], ...(ui ? { label: ui.outline } : {}) },
		...(ui ? {
			docFooter: { prev: ui.prev, next: ui.next },
			lastUpdated: { text: ui.lastUpdated },
			returnToTopLabel: ui.returnToTop,
			sidebarMenuLabel: ui.menu,
			darkModeSwitchLabel: ui.appearance,
			lightModeSwitchTitle: ui.toLight,
			darkModeSwitchTitle: ui.toDark,
			langMenuLabel: ui.language,
			notFound: { title: ui.notFound, linkText: ui.backHome },
		} : {}),
	};
}

function pageUrl(relativePath: string): string {
	return SITE + relativePath.replace(/(^|\/)index\.md$/, "$1").replace(/\.md$/, "");
}

function langOf(relativePath: string): Lang {
	const found = OTHERS.find(({ lang }) => relativePath.startsWith(lang + "/"));
	return found ? found.lang : "en";
}

function englishPath(relativePath: string): string {
	const lang = langOf(relativePath);
	return lang === "en" ? relativePath : relativePath.slice(lang.length + 1);
}

export default defineConfig({
	title: NAME,
	description: TEXT.en.description,
	base: "/p_lib/",
	cleanUrls: true,
	lastUpdated: true,
	sitemap: { hostname: SITE },
	locales: Object.fromEntries(LOCALES.map(({ lang, label, htmlLang }) => [
		lang === "en" ? "root" : lang,
		{ label, lang: htmlLang, ...(lang === "en" ? {} : { link: "/" + lang + "/" }), titleTemplate: ":title | " + TEXT[lang].titleSuffix, description: TEXT[lang].description, themeConfig: themeFor(lang) },
	])),
	head: [
		["link", { rel: "icon", type: "image/png", href: "/p_lib/logo.png" }],
		["link", { rel: "apple-touch-icon", href: "/p_lib/logo.png" }],
		["meta", { name: "theme-color", content: "#12151c" }],
		["meta", { name: "google-site-verification", content: "OLaUybKuw7bSQ0xlA-PNPrXT7zU022aqdXTYgtuMKdI" }],
		["meta", { name: "author", content: "PatocheOnGit" }],
		["meta", { name: "keywords", content: KEYWORDS }],
		["meta", { name: "robots", content: "index, follow, max-image-preview:large" }],
		["meta", { property: "og:site_name", content: "p_lib" }],
		["link", { rel: "alternate", type: "text/plain", title: "LLM-friendly documentation index", href: "/p_lib/llms.txt" }],
	],
	transformHead({ pageData }) {
		const rel = pageData.relativePath;
		const lang = langOf(rel);
		const t = TEXT[lang];
		const url = pageUrl(rel);
		const en = pageUrl(englishPath(rel));
		const locale = LOCALES.find((l) => l.lang === lang)!;
		const isHome = englishPath(rel) === "index.md";
		const title = isHome ? `${NAME}: ${t.tagline}` : `${pageData.title} | ${t.titleSuffix}`;
		const description = pageData.description || t.description;
		const image = SITE + "og.png";
		const head: HeadConfig[] = [
			["link", { rel: "canonical", href: url }],
			...LOCALES.filter(({ lang: l }) => l === "en" || existsSync(SITE_DIR + l + "/" + englishPath(rel)))
				.map(({ lang: l }): HeadConfig => ["link", { rel: "alternate", hreflang: l, href: l === "en" ? en : pageUrl(l + "/" + englishPath(rel)) }]),
			["link", { rel: "alternate", hreflang: "x-default", href: en }],
			["meta", { property: "og:locale", content: locale.og }],
			...LOCALES.filter((l) => l.lang !== lang).map((l): HeadConfig => ["meta", { property: "og:locale:alternate", content: l.og }]),
			["meta", { property: "og:type", content: isHome ? "website" : "article" }],
			["meta", { property: "og:title", content: title }],
			["meta", { property: "og:description", content: description }],
			["meta", { property: "og:url", content: url }],
			["meta", { property: "og:image", content: image }],
			["meta", { property: "og:image:width", content: "1200" }],
			["meta", { property: "og:image:height", content: "630" }],
			["meta", { property: "og:image:alt", content: t.ogAlt }],
			["meta", { name: "twitter:card", content: "summary_large_image" }],
			["meta", { name: "twitter:title", content: title }],
			["meta", { name: "twitter:description", content: description }],
			["meta", { name: "twitter:image", content: image }],
		];
		const home = lang === "en" ? SITE : SITE + lang + "/";
		const graph: object[] = [];
		if (isHome) {
			graph.push(
				{ "@type": "WebSite", "@id": home + "#website", url: home, name: NAME, description: t.description, inLanguage: lang },
				{
					"@type": "SoftwareSourceCode",
					"@id": SITE + "#software",
					name: NAME,
					description: t.description,
					url: SITE,
					codeRepository: REPO,
					programmingLanguage: ["Lua", "JavaScript"],
					runtimePlatform: "Garry's Mod",
					license: "https://opensource.org/licenses/MIT",
					version: "1.2.2",
					keywords: KEYWORDS,
					sameAs: [WORKSHOP.p_lib],
					author: { "@type": "Person", name: "PatocheOnGit", url: "https://github.com/PatocheOnGit" },
				},
			);
		} else {
			const section = englishPath(rel).split("/")[0] as keyof typeof t.sections;
			graph.push(
				{
					"@type": "TechArticle",
					headline: pageData.title,
					description,
					url,
					inLanguage: lang,
					image,
					isPartOf: { "@type": "WebSite", "@id": home + "#website", name: NAME, url: home },
					about: { "@type": "SoftwareSourceCode", name: NAME, codeRepository: REPO },
					...(pageData.lastUpdated ? { dateModified: new Date(pageData.lastUpdated).toISOString() } : {}),
				},
				{
					"@type": "BreadcrumbList",
					itemListElement: [
						{ "@type": "ListItem", position: 1, name: NAME, item: home },
						{ "@type": "ListItem", position: 2, name: t.sections[section] || section, item: home + section + "/" },
						{ "@type": "ListItem", position: 3, name: pageData.title, item: url },
					],
				},
			);
		}
		head.push(["script", { type: "application/ld+json" }, JSON.stringify({ "@context": "https://schema.org", "@graph": graph })]);
		return head;
	},
	vite: {
		plugins: [
			llmstxt({
				domain: "https://patocheongit.github.io",
				title: "p_lib",
				description: TEXT.en.tagline,
				ignoreFiles: OTHERS.map(({ lang }) => lang + "/**/*"),
				details: "p_lib is a Lua library for Garry's Mod (GMod) addons. Addons declare a manifest in lua/p_lib_addons/<id>.lua and get a context (PLib.Get(id)) with prefixed settings, network messages, storage, permissions, commands and translations. Optional modules: dev, ui (native Derma), web (Preact on GMod Chromium), world (zones, player state, input, clock, 3D2D) and packs (items, integrations, bases, screens, http, data). Workshop: " + WORKSHOP.p_lib + " Source: " + REPO,
			}),
		],
	},
	themeConfig: {
		logo: "/logo.png",
		socialLinks: [
			{ icon: "github", link: REPO },
			{ icon: { svg: '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><title>Steam Workshop</title><path fill="currentColor" d="M12 2 3 6.5v11L12 22l9-4.5v-11L12 2zm0 2.2 6.6 3.3L12 10.8 5.4 7.5 12 4.2zM5 9.1l6 3v7.6l-6-3V9.1zm8 10.6v-7.6l6-3v7.6l-6 3z"/></svg>' }, link: WORKSHOP.p_lib, ariaLabel: "Steam Workshop" },
		],
		search: {
			provider: "local",
			options: {
				locales: Object.fromEntries(OTHERS.map(({ lang }) => {
					const s = messages[lang].theme!.search;
					return [lang, { translations: {
						button: { buttonText: s.button, buttonAriaLabel: s.button },
						modal: {
							noResultsText: s.noResults,
							resetButtonTitle: s.reset,
							footer: { selectText: s.select, navigateText: s.navigate, closeText: s.close },
						},
					} }];
				})),
			},
		},
	},
	markdown: { theme: { light: "github-light", dark: "github-dark" } },
});
