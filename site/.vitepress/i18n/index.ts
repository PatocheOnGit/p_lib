// Every text of the site chrome, one folder per language and one file per category.
// The pages themselves are Markdown files: site/<page>.md for English, site/<lang>/<page>.md for the others.
import enSite from "./en/site.json";
import enHome from "./en/home.json";
import enSidebar from "./en/sidebar.json";
import frSite from "./fr/site.json";
import frHome from "./fr/home.json";
import frSidebar from "./fr/sidebar.json";
import frTheme from "./fr/theme.json";
import ruSite from "./ru/site.json";
import ruHome from "./ru/home.json";
import ruSidebar from "./ru/sidebar.json";
import ruTheme from "./ru/theme.json";
import ptSite from "./pt-br/site.json";
import ptHome from "./pt-br/home.json";
import ptSidebar from "./pt-br/sidebar.json";
import ptTheme from "./pt-br/theme.json";
import deSite from "./de/site.json";
import deHome from "./de/home.json";
import deSidebar from "./de/sidebar.json";
import deTheme from "./de/theme.json";

export type Lang = "en" | "fr" | "ru" | "pt-br" | "de";

export const messages = {
	en: { site: enSite, home: enHome, sidebar: enSidebar, theme: null },
	fr: { site: frSite, home: frHome, sidebar: frSidebar, theme: frTheme },
	ru: { site: ruSite, home: ruHome, sidebar: ruSidebar, theme: ruTheme },
	"pt-br": { site: ptSite, home: ptHome, sidebar: ptSidebar, theme: ptTheme },
	de: { site: deSite, home: deHome, sidebar: deSidebar, theme: deTheme },
};

export const PREFIX: Record<Lang, string> = { en: "", fr: "/fr", ru: "/ru", "pt-br": "/pt-br", de: "/de" };

export const LOCALES: { lang: Lang; label: string; htmlLang: string; og: string }[] = [
	{ lang: "en", label: "English", htmlLang: "en-US", og: "en_US" },
	{ lang: "fr", label: "Français", htmlLang: "fr-FR", og: "fr_FR" },
	{ lang: "ru", label: "Русский", htmlLang: "ru-RU", og: "ru_RU" },
	{ lang: "pt-br", label: "Português (Brasil)", htmlLang: "pt-BR", og: "pt_BR" },
	{ lang: "de", label: "Deutsch", htmlLang: "de-DE", og: "de_DE" },
];
