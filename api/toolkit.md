---
url: https://patocheongit.github.io/p_lib/api/toolkit.md
description: >-
  p_lib toolkit for Garry's Mod Lua: math and easings, in-place vectors,
  geometry, OKLab colors, formats, durations, promises, fuzzy search, seeded
  random.
---

# Toolkit

Pure functions, identical on both realms, tested offline.

## PLib.Math

| Function | |
|---|---|
| `Lerp(t, a, b)`, `InverseLerp(a, b, v)`, `Remap(v, inMin, inMax, outMin, outMax, clamped)` | |
| `Smoothstep(e0, e1, x)`, `Smootherstep(e0, e1, x)` | |
| `Approach(current, target, delta)` | moves by at most `delta` |
| `ExpDecay(current, target, rate, dt)` | framerate-independent smoothing |
| `SmoothDamp(current, target, velocity, smoothTime, dt, maxSpeed)` | returns `value, velocity` |
| `Spring(current, target, velocity, stiffness, damping, dt)` | returns `value, velocity` |
| `Round(v, decimals)`, `RoundTo(v, step)`, `Wrap(v, lo, hi)`, `PingPong(t, length)`, `Sign(v)`, `IsFinite(v)` | |
| `WrapAngle(a)`, `AngleDelta(from, to)`, `LerpAngle(t, a, b)` | degrees |
| `Sum`, `Mean`, `Median`, `Percentile(list, p)`, `StdDev` | |
| `Tween(t, from, to, easing)` | `easing`: a name of `Math.Ease` or a function |
| `CubicBezier(x1, y1, x2, y2)` | easing function, same as CSS `cubic-bezier` |
| `NiceScale(lo, hi, ticks)` | `first, last, step` with round steps (charts) |
| `Math.Ease.*` | `linear`, `in/out/inOut` + `Quad Cubic Quart Sine Expo Circ Back Bounce`, `outElastic`, `ease easeIn easeOut easeInOut` |

## PLib.Vec

Operations on `Vector` write into `out` (no allocation): `Set Add(out, a, b) Sub Scale(out, a, s) MulAdd(out, a, b, s) Lerp(out, t, a, b) Cross Normalize ClosestPointOnSegment(out, p, a, b) CatmullRom(out, t, p0, p1, p2, p3) QuadraticBezier(out, t, a, c, b) CubicBezier(out, t, a, c1, c2, b) LerpAngle(out, t, a, b) Predict(out, position, velocity, time, gravity) LeadTarget(out, shooter, target, targetVelocity, projectileSpeed)`.

Scalars: `Dot LengthSqr Length DistSqr Dist2DSqr DistanceToSegment(p, a, b) LaunchAngles(speed, distance, height, gravity)`.

`Vec.Path(points, samplesPerSegment)` → `path:Length()`, `path:At(distance, out)` (constant speed), `path:Sample(t, out)`.

## PLib.Geom

Numbers only, no tables: `RectContains RectIntersects RectIntersection RectUnion Fit(contentW, contentH, boxW, boxH) Cover Center`, `PointInPolygon(px, py, poly) PolygonArea PolygonCentroid ConvexHull(points)`, `SegmentIntersection ClosestPointOnSegment2D DistanceToSegment2D`, `PointInAABB AABBOverlap RayPlane RaySphere RayAABB`.

## PLib.Color

`Hex("#4f8cff")`, `ToHex(color, withAlpha)`, `ToHSV/FromHSV`, `ToHSL/FromHSL`, `ToOKLab/FromOKLab`, `ToOKLCH/FromOKLCH`, `Mix(a, b, t, out)` (in OKLab), `Lerp`, `WithAlpha`, `Lighten`, `Darken`, `Luminance`, `Contrast(a, b)` (WCAG ratio), `ReadableOn(background, light, dark)`, `Equal`, `Palette(accent, "dark"/"light")` (the theme generator).

## PLib.Format

| Function | English | French |
|---|---|---|
| `Number(1234.5, 1)` | `1,234.5` | `1 234,5` |
| `Compact(15300)` | `15k` | `15 k` |
| `Percent(0.256, 1)` | `25.6%` | `25,6 %` |
| `Bytes(2048)` | `2.0 KB` | `2,0 KB` |
| `Money(1500)` | `$1,500`, or the format of the active `economy` capability | `$1 500` |

The language is the player's (or pass a code as last argument). `RegisterLocale(code, def)` adds a locale.

## PLib.Time

`ParseDuration("1h30m", defaultUnit)` → seconds (`perm` gives `Time.PERMANENT`; French units accepted), `FormatDuration(seconds, { parts, short, lang })` (`2 hours 5 minutes`), `Clock(seconds, alwaysHours)` (`5:42`), `Relative(timestamp, now, lang)` (`3 minutes ago`).

## PLib.DS

`LRU(capacity)` (`Get Set Has Peek Delete Keys Size Clear`), `Ring(capacity)` (`Push Get Latest Iterate ToList Count Clear`), `Heap(compare)` (`Push Pop Peek Size Clear`), `Deque()` (`PushFront PushBack PopFront PopBack PeekFront PeekBack Size`), `Set(items)` (`Add Remove Has Items Size`), `Pool(factory, reset, limit)` (`Acquire Release Size`).

## PLib.Async

```lua
local p = PLib.Async.Promise(function(resolve, reject) ... end)
p:Then(onOk, onError):Catch(fn):Finally(fn)

PLib.Async.All({ p1, p2 }), Race(list), Resolve(v), Reject(e), Delay(seconds, value), Timeout(p, seconds, reason)
PLib.Async.Retry(fn, attempts, baseDelay)           -- fn returns a promise ; exponential backoff
PLib.Async.Wrap(fn, ...)                            -- callback(result, err) style to promise
PLib.Async.Debounce(fn, delay), Throttle(fn, interval)

PLib.Async.Run(function()
    local reply = PLib.Async.Await(A.Net.RequestAsync("balance"))   -- inside Run only
end)
```

## PLib.Serialize

`ToJS(value)` (JSON safe to embed in JavaScript: `</script>` and line separators escaped ; `Object(t)` forces an empty table to `{}`), `DecodeJSON(text, { maxBytes, maxDepth, maxNodes })`, `EncodeJSON(value, pretty)`, `Base64Encode/Decode`, `CRC32(s)` (same as `util.CRC`), `Hex(s)`, `SHA256(s)`.

## PLib.Text

UTF-8 aware: `Length Sub Lower Upper Codes ToCodes FromCodes`, `Fold(s)` (lowercase without accents), `Fuzzy(query, candidate)` (score or `nil`), `FuzzySearch(query, list, getText, limit)`, `Levenshtein(a, b, maxDistance)`, `Closest(word, candidates, maxDistance)` ("did you mean"), `EscapeHTML EscapePattern EscapeLike Slug Truncate Split StartsWith EndsWith`.

## PLib.Random

```lua
local rng = PLib.Random.New(42)          -- xoshiro128**, same sequence on server and clients
rng:Next() rng:Int(1, 6) rng:Float() rng:Float(10) rng:Float(-1, 1) rng:Bool(0.3)
rng:Pick(list) rng:Shuffle(list) rng:Gaussian(mean, deviation) rng:Weighted({ { "a", 1 }, { "b", 3 } })
rng:State() rng:SetState(state)

local loot = PLib.Random.LootTable({ { item = "gold", weight = 1, min = 1, max = 3 } }, { rolls = 2, unique = false })
loot:Roll(rng)                            -- { { item = "gold", count = 2 } }
PLib.Random.Hash(text)                    -- stable seed from a string
```

## PLib.Progression

```lua
local curve = PLib.Progression.Curve({ type = "exponential", base = 100, factor = 1.5 })
curve:XpFor(3)          -- 250: total xp needed to reach level 3
curve:LevelFor(400)     -- 3
curve:Progress(400)     -- 3, 150, 225, 0.667: level, xp into the level, xp the level needs, fraction
```

Types: `linear` (`base`, `step`), `exponential` (`base`, `factor`), `power` (`base`, `exponent`), `table` (`thresholds`) ; `maxLevel` caps every curve. `RoundNice(value, digits)` rounds prices to friendly numbers.
