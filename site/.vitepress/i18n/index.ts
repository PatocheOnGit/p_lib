// Every text of the site chrome, one folder per language and one file per category.
// The pages themselves are Markdown files: site/<page>.md for English, site/fr/<page>.md for French.
import enSite from "./en/site.json";
import enHome from "./en/home.json";
import enSidebar from "./en/sidebar.json";
import frSite from "./fr/site.json";
import frHome from "./fr/home.json";
import frSidebar from "./fr/sidebar.json";
import frTheme from "./fr/theme.json";

export type Lang = "en" | "fr";

export const messages = {
	en: { site: enSite, home: enHome, sidebar: enSidebar, theme: null },
	fr: { site: frSite, home: frHome, sidebar: frSidebar, theme: frTheme },
};

export const PREFIX: Record<Lang, string> = { en: "", fr: "/fr" };
