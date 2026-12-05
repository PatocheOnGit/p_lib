import { defineConfig, type HeadConfig } from "vitepress";
import llmstxt from "vitepress-plugin-llms";

const SITE = "https://patocheongit.github.io/p_lib/";
const REPO = "https://github.com/PatocheOnGit/p_lib";
const NAME = "p_lib";
const TAGLINE = "Shared Lua library for Garry's Mod addons";
const DESCRIPTION = "p_lib is a free, open-source Lua (GLua) library for Garry's Mod addons: addon loader, secure networking, settings, translations, storage, gameplay tools, and native Derma and HTML (Preact) interface kits.";
const KEYWORDS = "Garry's Mod, GMod, GLua, Lua library, GMod addon, Garry's Mod addon development, DarkRP, Derma, DHTML, Preact, net library, gmod framework";

function pageUrl(relativePath: string): string {
	const path = relativePath.replace(/(^|\/)index\.md$/, "$1").replace(/\.md$/, "");
	return SITE + path;
}

const SECTIONS: Record<string, string> = { guide: "Guide", api: "API reference", reference: "Reference", examples: "Examples" };

const guide = [
	{
		text: "Introduction",
		items: [
			{ text: "What is p_lib", link: "/guide/" },
			{ text: "Install (server owners)", link: "/guide/install" },
			{ text: "Your first addon", link: "/guide/first-addon" },
			{ text: "Core concepts", link: "/guide/concepts" },
		],
	},
	{
		text: "Building addons",
		items: [
			{ text: "Manifest", link: "/guide/manifest" },
			{ text: "The addon context", link: "/guide/context" },
			{ text: "Settings, preferences, permissions", link: "/guide/settings" },
			{ text: "Translations", link: "/guide/i18n" },
			{ text: "Networking", link: "/guide/networking" },
			{ text: "Storage and data", link: "/guide/storage" },
			{ text: "Commands", link: "/guide/commands" },
			{ text: "World and gameplay", link: "/guide/world" },
		],
	},
	{
		text: "Interfaces",
		items: [
			{ text: "Native UI", link: "/guide/native-ui" },
			{ text: "Web UI (HTML)", link: "/guide/web-ui" },
			{ text: "Charts and palette", link: "/guide/charts-palette" },
		],
	},
	{
		text: "Packs",
		items: [
			{ text: "Overview", link: "/guide/packs" },
			{ text: "Items and inventories", link: "/guide/items" },
			{ text: "Integrations", link: "/guide/integrations" },
			{ text: "Weapon and entity bases", link: "/guide/bases" },
			{ text: "Screens on entities", link: "/guide/screens" },
			{ text: "HTTP and images", link: "/guide/http" },
		],
	},
	{
		text: "Quality",
		items: [
			{ text: "Testing", link: "/guide/testing" },
			{ text: "Security rules", link: "/guide/security" },
			{ text: "Performance", link: "/guide/performance" },
			{ text: "Shipping an addon", link: "/guide/release" },
		],
	},
];

const api = [
	{
		text: "API reference",
		items: [
			{ text: "Overview", link: "/api/" },
			{ text: "Kernel", link: "/api/kernel" },
			{ text: "Toolkit", link: "/api/toolkit" },
			{ text: "Services", link: "/api/services" },
			{ text: "World", link: "/api/world" },
			{ text: "Native UI", link: "/api/ui" },
			{ text: "Web UI", link: "/api/web" },
			{ text: "Packs", link: "/api/packs" },
			{ text: "Tests and benchmarks", link: "/api/dev" },
		],
	},
	{
		text: "Reference",
		items: [
			{ text: "Settings", link: "/reference/settings" },
			{ text: "Commands", link: "/reference/commands" },
			{ text: "Hooks", link: "/reference/hooks" },
		],
	},
];

const examples = [
	{
		text: "Examples",
		items: [
			{ text: "Overview", link: "/examples/" },
			{ text: "Hello world", link: "/examples/hello" },
			{ text: "Web shop with inventory", link: "/examples/shop" },
			{ text: "Zone with a HUD", link: "/examples/zone-hud" },
			{ text: "Discord logs", link: "/examples/discord" },
			{ text: "Custom economy", link: "/examples/economy" },
			{ text: "Interactive screen", link: "/examples/screen" },
		],
	},
];

export default defineConfig({
	title: NAME,
	titleTemplate: ":title | p_lib, Garry's Mod Lua library",
	description: DESCRIPTION,
	base: "/p_lib/",
	lang: "en-US",
	cleanUrls: true,
	lastUpdated: true,
	sitemap: { hostname: SITE },
	head: [
		["link", { rel: "icon", type: "image/png", href: "/p_lib/logo.png" }],
		["link", { rel: "apple-touch-icon", href: "/p_lib/logo.png" }],
		["meta", { name: "theme-color", content: "#12151c" }],
		["meta", { name: "author", content: "PatocheOnGit" }],
		["meta", { name: "keywords", content: KEYWORDS }],
		["meta", { name: "robots", content: "index, follow, max-image-preview:large" }],
		["meta", { property: "og:site_name", content: "p_lib" }],
		["meta", { property: "og:locale", content: "en_US" }],
		["link", { rel: "alternate", type: "text/plain", title: "LLM-friendly documentation index", href: "/p_lib/llms.txt" }],
	],
	transformHead({ pageData }) {
		const url = pageUrl(pageData.relativePath);
		const isHome = pageData.relativePath === "index.md";
		const title = isHome ? `${NAME}: ${TAGLINE}` : `${pageData.title} | p_lib, Garry's Mod Lua library`;
		const description = pageData.description || DESCRIPTION;
		const image = SITE + "og.png";
		const head: HeadConfig[] = [
			["link", { rel: "canonical", href: url }],
			["meta", { property: "og:type", content: isHome ? "website" : "article" }],
			["meta", { property: "og:title", content: title }],
			["meta", { property: "og:description", content: description }],
			["meta", { property: "og:url", content: url }],
			["meta", { property: "og:image", content: image }],
			["meta", { property: "og:image:width", content: "1200" }],
			["meta", { property: "og:image:height", content: "630" }],
			["meta", { property: "og:image:alt", content: "p_lib, the shared library for Garry's Mod addons" }],
			["meta", { name: "twitter:card", content: "summary_large_image" }],
			["meta", { name: "twitter:title", content: title }],
			["meta", { name: "twitter:description", content: description }],
			["meta", { name: "twitter:image", content: image }],
		];
		const graph: object[] = [];
		if (isHome) {
			graph.push(
				{ "@type": "WebSite", "@id": SITE + "#website", url: SITE, name: NAME, description: DESCRIPTION, inLanguage: "en" },
				{
					"@type": "SoftwareSourceCode",
					"@id": SITE + "#software",
					name: NAME,
					description: DESCRIPTION,
					url: SITE,
					codeRepository: REPO,
					programmingLanguage: ["Lua", "JavaScript"],
					runtimePlatform: "Garry's Mod",
					license: "https://opensource.org/licenses/MIT",
					version: "1.0.0",
					keywords: KEYWORDS,
					author: { "@type": "Person", name: "PatocheOnGit", url: "https://github.com/PatocheOnGit" },
				},
			);
		} else {
			const section = pageData.relativePath.split("/")[0];
			graph.push(
				{
					"@type": "TechArticle",
					headline: pageData.title,
					description,
					url,
					inLanguage: "en",
					image,
					isPartOf: { "@type": "WebSite", "@id": SITE + "#website", name: NAME, url: SITE },
					about: { "@type": "SoftwareSourceCode", name: NAME, codeRepository: REPO },
					...(pageData.lastUpdated ? { dateModified: new Date(pageData.lastUpdated).toISOString() } : {}),
				},
				{
					"@type": "BreadcrumbList",
					itemListElement: [
						{ "@type": "ListItem", position: 1, name: NAME, item: SITE },
						{ "@type": "ListItem", position: 2, name: SECTIONS[section] || section, item: SITE + section + "/" },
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
				description: TAGLINE,
				details: "p_lib is a Lua library for Garry's Mod (GMod) addons. Addons declare a manifest in lua/p_lib_addons/<id>.lua and get a context (PLib.Get(id)) with prefixed settings, network messages, storage, permissions, commands and translations. Optional modules: dev, ui (native Derma), web (Preact on GMod Chromium), world (zones, player state, input, clock, 3D2D) and packs (items, integrations, bases, screens, http, data). Source: https://github.com/PatocheOnGit/p_lib",
			}),
		],
	},
	themeConfig: {
		logo: "/logo.png",
		nav: [
			{ text: "Guide", link: "/guide/", activeMatch: "/guide/" },
			{ text: "API", link: "/api/", activeMatch: "/api/|/reference/" },
			{ text: "Examples", link: "/examples/", activeMatch: "/examples/" },
			{ text: "1.0.0", items: [{ text: "Changelog", link: "https://github.com/PatocheOnGit/p_lib/blob/main/CHANGELOG.md" }] },
		],
		sidebar: { "/guide/": guide, "/api/": api, "/reference/": api, "/examples/": examples },
		socialLinks: [{ icon: "github", link: "https://github.com/PatocheOnGit/p_lib" }],
		search: { provider: "local" },
		editLink: { pattern: "https://github.com/PatocheOnGit/p_lib/edit/main/site/:path", text: "Edit this page on GitHub" },
		outline: { level: [2, 3] },
		footer: { message: "MIT licensed.", copyright: "p_lib" },
	},
	markdown: { theme: { light: "github-light", dark: "github-dark" } },
});
