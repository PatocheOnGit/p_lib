---
description: "Kit d'interface Derma native pour Garry's Mod : thèmes générés, mise à l'échelle, polices, icônes, formes arrondies avec RNDX, 24 composants, notifications et menu de réglages."
---

# Interface native

Ajoutez `"ui"` à `uses`. Tout ce qui suit est côté client.

## Échelle, thème, polices

- `PLib.UI.S(px)` adapte une taille pensée pour du 1080p à l'écran du joueur (de 0,75 à 2, multiplié par sa préférence `p_lib_ui_scale`). Écrivez chaque taille avec `S()`.
- `PLib.UI.Theme.Color("primary")` donne une couleur du thème actif. 24 jetons : `bg surface surfaceHover surfaceActive header primary success warning danger info text textMuted textOnAccent border focus overlay shadow`... Les thèmes `dark`, `light` et `contrast` sont générés depuis une couleur d'accent (`p_lib.uiAccent`) ; les joueurs peuvent choisir le leur si `p_lib.uiThemeChoice` est activé.
- `PLib.UI.Fonts.Get("md", "semibold")` renvoie un nom de police construit pour l'échelle actuelle (tailles `xs sm md lg xl xxl` ou un nombre de pixels, graisses `regular medium semibold bold`). Les polices sont reconstruites quand l'échelle, le thème ou la langue change.

```lua
local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

function PANEL:Paint(w, h)
    Draw.Box(0, 0, w, h, Theme.Color("surface"), S(6))
    Draw.Icon("star", S(10), S(10), S(20))
    Draw.Text("Hello", Fonts.Get("lg", "semibold"), S(40), h / 2, Theme.Color("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end
```

`Draw` utilise les shaders RNDX pour des boîtes arrondies, ombres et flous lisses quand ils sont disponibles, et se rabat sur des polygones sinon.

## Composants

Créez-les avec `vgui.Create("PLib.<Name>")` :

| Composant | Notes |
|---|---|
| `Frame` | `UI.Frame(title, { w, h, minW, minH, maxW, maxH })`, `:GetBody()`, `:Open()`, `:Close()`, `:SetIcon`, `:SetRememberKey` (garde taille et position), actions d'en-tête |
| `Button`, `IconButton` | `:SetLabel`, `:SetIcon`, `:SetVariant("primary"/"success"/"warning"/"danger"/"subtle"/"ghost")`, `:SetLoading` |
| `Label` | `UI.Label(parent, text, size, weight)`, `:SetWrap` |
| `TextEntry` | `:SetPlaceholder`, `:SetMaxLength` (compte en UTF-8), `:SetCounter`, `:SetValidator(fn)`, `OnValueChanged` |
| `Toggle`, `Checkbox`, `Slider` | `:SetValue`, `:GetValue`, `OnChange` ; curseur `:SetRange(min, max, step)` |
| `Dropdown` | `:SetOptions({ { value = ..., label = ..., icon = ... } })`, `:SetValue`, `OnSelect(value)` |
| `Tabs` | `:AddTab(id, label, icon, builder)`, `:SetActive(id)`, `:GetActive()` |
| `Sidebar` | `:SetItems(items)`, `:SetActive(id)` |
| `ScrollPanel` | défilement fluide, barre aux couleurs du thème |
| `VirtualList`, `Table` | des milliers de lignes, seules les lignes visibles sont dessinées ; colonnes, tri, `Pager` |
| `Grid`, `Stack`, `Card` | mise en page : grille adaptative (`SetMinCellWidth`), piles, cartes titrées |
| `Progress`, `Spinner`, `Badge`, `Avatar` | retours visuels |
| `Chart` | graphiques en courbe, aire, barres et anneau ([Graphiques](./charts-palette)) |

Dialogues et menus : `UI.Confirm(title, message, label, onConfirm, danger)`, `UI.Prompt(title, message, default, onSubmit, opts)`, `UI.Menu(items, x, y)`, `UI.SetTooltip(panel, text)`.

```lua
local frame = UI.Frame("Shop", { w = 0.5, h = 0.6, minW = 520, minH = 360 })
frame:SetIcon("money")
local tabs = vgui.Create("PLib.Tabs", frame:GetBody())
tabs:Dock(FILL)
tabs:AddTab("buy", "Buy", "plus", function(page) buildBuyPage(page) end)
tabs:AddTab("sell", "Sell", "minus", function(page) buildSellPage(page) end)
frame:Open()
```

## Notifications

Quand `p_lib.toasts` est activé, `A.Notify` et `PLib.Notify` affichent des notifications au style du thème au lieu de celles de GMod. `PLib.UI.Toasts.Push(text, kind, { seconds, sound })` en affiche une directement. Remplacez complètement l'affichage avec le hook `PLib.Notify.Show`.

## Menu de réglages

`p_lib menu` (ou `!plib`) ouvre un menu généré à partir de vos réglages et préférences : le bon éditeur pour chaque type, recherche, retour à la valeur par défaut, libellés traduits. Vous n'écrivez aucune interface de réglages.

## Animations

`UI.Anim.To(panel, "fraction", 1, 0.2, "outCubic")` anime un champ avec un seul hook `Think` partagé, qui s'arrête quand rien ne bouge. `UI.MotionEnabled()` respecte la préférence « réduire les animations » du joueur.

## Galerie

`p_lib_lab gallery` montre chaque composant, état, icône, forme, graphique et thème. C'est le moyen le plus rapide de voir ce qui existe.
