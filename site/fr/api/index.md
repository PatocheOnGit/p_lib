---
description: "Référence de l'API de p_lib pour le Lua de Garry's Mod (GLua) : noyau, boîte à outils, services, monde, interface native, interface web, packs et tests."
---

# Référence de l'API

Tout se trouve sous la globale `PLib`. Préférez le contexte de votre addon (`PLib.Get(id)`) pour les réglages, le réseau, le stockage, les commandes et les traductions : il préfixe les noms pour vous ([Le contexte d'addon](/fr/guide/context)).

| Page | Contenu | Chargé |
|---|---|---|
| [Noyau](./kernel) | `Util`, `Log`, `Version`, `Events`, `RateLimit`, `Loader`, addons | toujours |
| [Boîte à outils](./toolkit) | `Math`, `Vec`, `Geom`, `Color`, `Format`, `Time`, `DS`, `Async`, `Serialize`, `Text`, `Random`, `Progression` | toujours |
| [Services](./services) | `Schema`, `I18n`, `Config`, `Prefs`, `Perm`, `Net`, `Sync`, `Notify`, `Storage`, `Commands`, `Scheduler`, `Capabilities`, `Content` | toujours |
| [Monde](./world) | `Trace`, `Spatial`, `Zones`, `Entities`, `State`, `Players`, `Input`, `Clock`, `Chat`, `Audio`, `Diag`, `World3D`, `Camera`, `Effects` | `uses = { "world" }` |
| [Interface native](./ui) | `UI`, `Theme`, `Fonts`, `Icons`, `Draw`, `Shapes`, `Anim`, `Layout`, composants, `Toasts`, `Hub`, `Palette`, `Derma` | `uses = { "ui" }` |
| [Interface web](./web) | `Web` (Lua) et `@p_lib/web` (JavaScript) | `uses = { "web" }` |
| [Packs](./packs) | `Integrations`, `Http`, `Images`, `Data`, `Files`, `Items`, `Bases`, `Screens` | selon le pack |
| [Tests et benchmarks](./dev) | `Test`, `Bench` | `uses = { "dev" }` |

Tables de référence : [réglages](/fr/reference/settings), [commandes](/fr/reference/commands), [hooks](/fr/reference/hooks).

## Conventions

- Colonnes **Realm** : `sh` les deux, `sv` serveur, `cl` client.
- Les fonctions qui prennent un argument `out` y écrivent le résultat et le renvoient : aucune allocation.
- Les fonctions qui renvoient une **promesse** renvoient une promesse `PLib.Async` (`:Then(onOk, onError)`, `:Catch`, `:Finally`, `PLib.Async.Await` à l'intérieur de `PLib.Async.Run`).
- Les callbacks sont protégés : une erreur dans votre callback est journalisée, elle ne casse jamais p_lib.
