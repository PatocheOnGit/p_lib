---
description: "Boîte à outils de p_lib pour le Lua de Garry's Mod : maths et courbes d'animation, vecteurs sur place, géométrie, couleurs OKLab, formats, durées, promesses, recherche floue, aléatoire reproductible."
---

# Boîte à outils

Des fonctions pures, identiques des deux côtés, testées hors jeu.

## PLib.Math

| Fonction | |
|---|---|
| `Lerp(t, a, b)`, `InverseLerp(a, b, v)`, `Remap(v, inMin, inMax, outMin, outMax, clamped)` | |
| `Smoothstep(e0, e1, x)`, `Smootherstep(e0, e1, x)` | |
| `Approach(current, target, delta)` | avance d'au plus `delta` |
| `ExpDecay(current, target, rate, dt)` | lissage indépendant du nombre d'images par seconde |
| `SmoothDamp(current, target, velocity, smoothTime, dt, maxSpeed)` | renvoie `value, velocity` |
| `Spring(current, target, velocity, stiffness, damping, dt)` | renvoie `value, velocity` |
| `Round(v, decimals)`, `RoundTo(v, step)`, `Wrap(v, lo, hi)`, `PingPong(t, length)`, `Sign(v)`, `IsFinite(v)` | |
| `WrapAngle(a)`, `AngleDelta(from, to)`, `LerpAngle(t, a, b)` | degrés |
| `Sum`, `Mean`, `Median`, `Percentile(list, p)`, `StdDev` | |
| `Tween(t, from, to, easing)` | `easing` : un nom de `Math.Ease` ou une fonction |
| `CubicBezier(x1, y1, x2, y2)` | fonction de courbe, identique au `cubic-bezier` de CSS |
| `NiceScale(lo, hi, ticks)` | `first, last, step` avec des pas arrondis (graphiques) |
| `Math.Ease.*` | `linear`, `in/out/inOut` + `Quad Cubic Quart Sine Expo Circ Back Bounce`, `outElastic`, `ease easeIn easeOut easeInOut` |

## PLib.Vec

Les opérations sur `Vector` écrivent dans `out` (aucune allocation) : `Set Add(out, a, b) Sub Scale(out, a, s) MulAdd(out, a, b, s) Lerp(out, t, a, b) Cross Normalize ClosestPointOnSegment(out, p, a, b) CatmullRom(out, t, p0, p1, p2, p3) QuadraticBezier(out, t, a, c, b) CubicBezier(out, t, a, c1, c2, b) LerpAngle(out, t, a, b) Predict(out, position, velocity, time, gravity) LeadTarget(out, shooter, target, targetVelocity, projectileSpeed)`.

Scalaires : `Dot LengthSqr Length DistSqr Dist2DSqr DistanceToSegment(p, a, b) LaunchAngles(speed, distance, height, gravity)`.

`Vec.Path(points, samplesPerSegment)` → `path:Length()`, `path:At(distance, out)` (vitesse constante), `path:Sample(t, out)`.

## PLib.Geom

Uniquement des nombres, aucune table : `RectContains RectIntersects RectIntersection RectUnion Fit(contentW, contentH, boxW, boxH) Cover Center`, `PointInPolygon(px, py, poly) PolygonArea PolygonCentroid ConvexHull(points)`, `SegmentIntersection ClosestPointOnSegment2D DistanceToSegment2D`, `PointInAABB AABBOverlap RayPlane RaySphere RayAABB`.

## PLib.Color

`Hex("#4f8cff")`, `ToHex(color, withAlpha)`, `ToHSV/FromHSV`, `ToHSL/FromHSL`, `ToOKLab/FromOKLab`, `ToOKLCH/FromOKLCH`, `Mix(a, b, t, out)` (en OKLab), `Lerp`, `WithAlpha`, `Lighten`, `Darken`, `Luminance`, `Contrast(a, b)` (rapport WCAG), `ReadableOn(background, light, dark)`, `Equal`, `Palette(accent, "dark"/"light")` (le générateur de thèmes).

## PLib.Format

| Fonction | Anglais | Français |
|---|---|---|
| `Number(1234.5, 1)` | `1,234.5` | `1 234,5` |
| `Compact(15300)` | `15k` | `15 k` |
| `Percent(0.256, 1)` | `25.6%` | `25,6 %` |
| `Bytes(2048)` | `2.0 KB` | `2,0 KB` |
| `Money(1500)` | `$1,500`, ou le format de la capacité `economy` active | `$1 500` |

La langue est celle du joueur (ou passez un code en dernier argument). `RegisterLocale(code, def)` ajoute une locale.

## PLib.Time

`ParseDuration("1h30m", defaultUnit)` → secondes (`perm` donne `Time.PERMANENT` ; unités françaises acceptées), `FormatDuration(seconds, { parts, short, lang })` (`2 heures 5 minutes`), `Clock(seconds, alwaysHours)` (`5:42`), `Relative(timestamp, now, lang)` (`il y a 3 minutes`).

## PLib.DS

`LRU(capacity)` (`Get Set Has Peek Delete Keys Size Clear`), `Ring(capacity)` (`Push Get Latest Iterate ToList Count Clear`), `Heap(compare)` (`Push Pop Peek Size Clear`), `Deque()` (`PushFront PushBack PopFront PopBack PeekFront PeekBack Size`), `Set(items)` (`Add Remove Has Items Size`), `Pool(factory, reset, limit)` (`Acquire Release Size`).

## PLib.Async

```lua
local p = PLib.Async.Promise(function(resolve, reject) ... end)
p:Then(onOk, onError):Catch(fn):Finally(fn)

PLib.Async.All({ p1, p2 }), Race(list), Resolve(v), Reject(e), Delay(seconds, value), Timeout(p, seconds, reason)
PLib.Async.Retry(fn, attempts, baseDelay)           -- fn renvoie une promesse ; attente exponentielle
PLib.Async.Wrap(fn, ...)                            -- style callback(result, err) vers promesse
PLib.Async.Debounce(fn, delay), Throttle(fn, interval)

PLib.Async.Run(function()
    local reply = PLib.Async.Await(A.Net.RequestAsync("balance"))   -- uniquement dans Run
end)
```

## PLib.Serialize

`ToJS(value)` (JSON sûr à insérer dans du JavaScript : `</script>` et séparateurs de ligne échappés ; `Object(t)` force une table vide en `{}`), `DecodeJSON(text, { maxBytes, maxDepth, maxNodes })`, `EncodeJSON(value, pretty)`, `Base64Encode/Decode`, `CRC32(s)` (identique à `util.CRC`), `Hex(s)`, `SHA256(s)`.

## PLib.Text

Compatible UTF-8 : `Length Sub Lower Upper Codes ToCodes FromCodes`, `Fold(s)` (minuscules sans accents), `Fuzzy(query, candidate)` (score ou `nil`), `FuzzySearch(query, list, getText, limit)`, `Levenshtein(a, b, maxDistance)`, `Closest(word, candidates, maxDistance)` (« vouliez-vous dire »), `EscapeHTML EscapePattern EscapeLike Slug Truncate Split StartsWith EndsWith`.

## PLib.Random

```lua
local rng = PLib.Random.New(42)          -- xoshiro128**, même suite sur le serveur et les clients
rng:Next() rng:Int(1, 6) rng:Float() rng:Float(10) rng:Float(-1, 1) rng:Bool(0.3)
rng:Pick(list) rng:Shuffle(list) rng:Gaussian(mean, deviation) rng:Weighted({ { "a", 1 }, { "b", 3 } })
rng:State() rng:SetState(state)

local loot = PLib.Random.LootTable({ { item = "gold", weight = 1, min = 1, max = 3 } }, { rolls = 2, unique = false })
loot:Roll(rng)                            -- { { item = "gold", count = 2 } }
PLib.Random.Hash(text)                    -- graine stable à partir d'une chaîne
```

## PLib.Progression

```lua
local curve = PLib.Progression.Curve({ type = "exponential", base = 100, factor = 1.5 })
curve:XpFor(3)          -- 250 : xp totale pour atteindre le niveau 3
curve:LevelFor(400)     -- 3
curve:Progress(400)     -- 3, 150, 225, 0.667 : niveau, xp dans le niveau, xp nécessaire au niveau, fraction
```

Types : `linear` (`base`, `step`), `exponential` (`base`, `factor`), `power` (`base`, `exponent`), `table` (`thresholds`) ; `maxLevel` plafonne chaque courbe. `RoundNice(value, digits)` arrondit les prix à des nombres agréables.
