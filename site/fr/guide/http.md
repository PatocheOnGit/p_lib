---
description: "HTTP sortant depuis un serveur Garry's Mod avec p_lib : liste d'hôtes autorisés, limites de fréquence, webhooks Discord, aides JSON et téléchargement d'images sûr pour les joueurs."
---

# HTTP et images

Ajoutez `"http"` à `uses`.

## Requêtes du serveur

Désactivées par défaut. Le propriétaire du serveur les active et liste les hôtes autorisés :

```
p_lib config p_lib.httpEnabled true
p_lib config p_lib.httpHosts ["discord.com", "*.example.org"]
```

```lua
A.Http.Get("https://api.example.org/status"):Then(function(res)
    local data = A.Http.JSON(res)               -- décodage JSON borné
    print(res.code, res.ms, data and data.ok)
end, function(err) A.Log.Warn("status failed: %s", err) end)

A.Http.PostJSON("https://api.example.org/events", { kind = "round_end", winner = name })
A.Http.Discord(webhookUrl, { content = "Round over", embeds = { ... } })
```

Règles appliquées à chaque requête :

- HTTPS uniquement, hôte présent dans `p_lib.httpHosts` (`*.example.org` ne correspond qu'aux sous-domaines), aucun identifiant dans l'URL ;
- en-têtes sans retour à la ligne, corps jusqu'à 1 Mo, réponse jusqu'à `p_lib.httpMaxBytes`, délai `p_lib.httpTimeout` ;
- `p_lib.httpPerMinute` requêtes par minute et par addon ;
- n'utilisez jamais une URL tapée par un joueur.

`Http.Discord` vérifie l'URL du webhook, coupe le message à 2000 caractères et désactive les mentions.

## Moteur

Quand le module binaire [gmsv_reqwest](https://github.com/WilliamVenner/gmsv_reqwest) ou [gmsv_chttp](https://github.com/timschumi/gmod-chttp) est installé sur le serveur, les requêtes passent par lui (meilleure prise en charge de TLS, erreurs plus claires) ; sinon par le `HTTP` de GMod. `p_lib.httpBackend` en impose un (`auto`, `reqwest`, `chttp`, `gmod`) et `p_lib hosts` indique celui qui est utilisé.

## Images pour les joueurs (client)

```lua
PLib.Images.Get("https://cdn.example.org/banner.png"):Then(function(img)
    surface.SetMaterial(img.material)          -- natif
    view:Set("banner", img.asset)               -- ou dans une page web (URL asset://)
end)
```

Les hôtes doivent figurer dans `p_lib.imageHosts` (vide par défaut). Seuls les vrais fichiers PNG et JPEG jusqu'à `p_lib.imageMaxBytes` sont gardés, en cache dans `data/p_lib/images/`.

### Hôtes déclarés par un addon

Un addon qui a besoin de son propre hôte d'images (un CDN d'emojis, par exemple) le déclare une fois, dans un fichier partagé :

```lua
A.Images.Hosts({ "cdn.example.org" })                                     -- crée le réglage my_addon.imageHosts
A.Images.Get("https://cdn.example.org/a.png"):Then(function(img) end)     -- client
```

Le propriétaire du serveur voit et modifie cette liste dans le menu, coupe d'un coup les listes de tous les addons avec `p_lib.addonImageHosts`, et `p_lib hosts` liste tous les hôtes que le serveur et les joueurs peuvent joindre.
