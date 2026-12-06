---
description: "Interfaces HTML dans Garry's Mod avec p_lib : applications Preact sur le Chromium de GMod, pont Lua validé, CSP stricte, avatars et modèles natifs dans la page, serveur de dev."
---

# Interface web (HTML)

Ajoutez `"web"` à `uses`. Les interfaces web sont des applications Preact qui tournent dans le Chromium de GMod (version 86 sous Windows, la branche par défaut depuis décembre 2026). Le runtime de p_lib (Preact, signals, composants, pont) est livré une seule fois par p_lib ; le bundle de votre application ne contient que votre code.

## Quand l'utiliser

Utilisez le HTML pour les écrans riches : tableaux de bord, boutiques, longs formulaires, grands tableaux. Gardez en natif les HUD, les éléments toujours visibles et les menus critiques : une page coûte plus cher par image, et un joueur peut désactiver les vues web (`p_lib_web_disable`). Ne gardez jamais une page plein écran animée en permanence.

## Une application

```
my_addon/web/shop/index.jsx    source (non livrée)
my_addon/web/shop/style.css
my_addon/web/shop/dev.js       fausses données pour le serveur de dev (non livré)
```

```jsx
import { useState } from "preact/hooks";
import { mount, useStore, useT, request, Card, Stack, Button, Text, Table } from "@p_lib/web";
import "./style.css";

const T = useT("my_addon.shop");

function App() {
    const items = useStore("items", []);
    const money = useStore("money", 0);
    const [busy, setBusy] = useState(null);
    const buy = (id) => {
        setBusy(id);
        request("buy", { item: id }).finally(() => setBusy(null));
    };
    return (
        <Stack gap={3} pad={4}>
            <Text size="lg">{T("money", { n: money })}</Text>
            <Card title={T("title")}>
                {items.map((it) => (
                    <Stack dir="row" gap={2} align="center" key={it.id}>
                        <Text>{it.name}</Text>
                        <Button size="sm" loading={busy === it.id} onClick={() => buy(it.id)}>{T("buy")}</Button>
                    </Stack>
                ))}
            </Card>
        </Stack>
    );
}

mount(App);
```

## La construire

`node web/build.mjs --app my_addon/web/shop/index.jsx --id my_addon.shop --out my_addon/lua/my_addon/web --name shop` transforme l'application en fichiers `cl_bundle_shop_*.lua` (découpés sous la limite de 64 Ko). Listez le dossier dans votre manifeste : `files = { ..., "web/*", "cl_shop.lua" }`. Le build refuse `innerHTML`, `eval`, l'accès réseau et les API absentes de Chromium 80 (la version des clients Linux et macOS 64 bits ; Windows utilise la 86), et le code produit vise Chromium 80.

## L'ouvrir (Lua, client)

```lua
PLib.Web.RegisterApp("my_addon.shop", { namespaces = { "my_addon" } })

local view = PLib.Web.Window("my_addon.shop", {
    title = A.L("shop.title"),
    icon = "money",
    size = { w = 0.5, h = 0.6, minW = 520, minH = 360 },
    state = PLib.Serialize.Object({ items = catalog(), money = 0 }),
    handlers = {
        buy = {
            schema = { type = "struct", fields = { item = { type = "string", maxLength = 32, pattern = "^[%w_]+$" } } },
            fn = function(view, data) return A.Net.RequestAsync("buy", data) end,
        },
    },
    fallback = function(parent, view) return buildNativeShop(parent) end,
})

view:Set("money", 120)            -- met à jour useStore("money") dans la page
view:Emit("flash", { text = "Sold!" })
```

- `Web.Open(id, opts)` crée la vue dans n'importe quel panneau (`parent`, `dock`) ; `Web.Window` la place dans une fenêtre p_lib.
- Les messages de la page sont rejetés s'ils ne sont pas déclarés avec `handlers` (ou `view:Handle`) ; ils sont vérifiés par schéma, limités en taille et en fréquence.
- Un gestionnaire peut renvoyer une valeur ou une promesse `PLib.Async` : elle répond au `request()` de la page.
- Les mises à jour Lua → page sont groupées en un seul appel par image ; plusieurs `Set` sur un même chemin ne gardent que la dernière valeur.
- `fallback(parent, view)` construit une version native quand les vues web sont coupées ou indisponibles (`view.reason` : `disabled`, `player`, `awesomium`, `missing`, `runtime`, `bundle`, `size`).

## Dans la page

| API | Usage |
|---|---|
| `useStore(path, fallback)`, `store` | valeurs envoyées par Lua avec `view:Set`, réactives |
| `request(type, data)` → promesse, `send(type, data)` | appeler un gestionnaire Lua |
| `useEvent(name, fn)`, `on(name, fn)` | événements envoyés avec `view:Emit` |
| `t(key, args)`, `useT(namespace)` | phrases des espaces de noms enregistrés, pluriels compris |
| `useRequest(type)` | `[run, { loading, error, data }]` |
| composants | `Button Card Stack Grid Text Heading Badge Empty Progress Spinner Tooltip Icon Field TextField Toggle Checkbox Slider Select Tabs Modal VirtualList Table Avatar Model SpawnIcon Chart Donut Sparkline CommandPalette` |

Les styles utilisent les variables CSS `--pl-*` générées depuis le thème natif actif, et `1rem` suit l'échelle de l'interface : les deux kits ont le même aspect et la même taille, et la page se redessine quand le joueur change de thème ou de langue.

## Des éléments natifs dans une page

`<Avatar steamid={...} />`, `<Model model="models/..." />` et `<SpawnIcon model="..." />` réservent un rectangle dans la page ; p_lib place un vrai panneau natif par-dessus et le déplace quand la page défile.

## Sécurité

- Content Security Policy : pas de réseau, pas de scripts externes, images uniquement depuis les fichiers du jeu et les hôtes de `p_lib.webImageHosts`.
- Le runtime retire `dangerouslySetInnerHTML`, les URL `javascript:` et les gestionnaires d'événements en texte de chaque élément ; le texte est toujours échappé.
- La navigation hors de la page est bloquée ; `SetAllowLua` reste désactivé.
- La page ne fait que demander : le serveur revérifie tout.

## Serveur de dev

`node web/build.mjs --watch --serve 5173` sert votre application sur `http://localhost:5173/?app=shop` avec rechargement à chaud, vraies phrases, icônes et polices de p_lib, et les fausses données de votre `dev.js` (`devHandlers.buy = (data) => ...`, `store.set(...)`). En jeu, avec `developer 1`, `p_lib_web_dev http://localhost:5173/` charge l'application depuis le serveur de dev au lieu du bundle.

## Limites

Une page est transmise à Chromium dans une URL : les pages de plus de 1400 Ko ne se chargent jamais (repli `size`). Envoyez les grosses données avec `view:Set` après l'ouverture, pas dans le bundle.
