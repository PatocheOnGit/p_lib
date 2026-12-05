---
layout: home
title: "p_lib: Shared Lua library for Garry's Mod (GMod) addons"
titleTemplate: false
description: "p_lib is a free, open-source Lua (GLua) library for Garry's Mod addons: addon loader, secure networking, settings, translations, storage, gameplay tools, and native Derma and HTML (Preact) interface kits."

hero:
  name: p_lib
  text: The shared library for Garry's Mod addons
  tagline: Loading, secure networking, settings, translations, storage, gameplay tools, and two interface kits (native and HTML) that look the same. Write the addon, not the plumbing.
  image:
    src: /logo.png
    alt: p_lib
  actions:
    - theme: brand
      text: Build your first addon
      link: /guide/first-addon
    - theme: alt
      text: API reference
      link: /api/
    - theme: alt
      text: GitHub
      link: https://github.com/PatocheOnGit/p_lib

features:
  - title: p_lib loads your addon
    details: A manifest declares your files, dependencies and the parts of p_lib you use. Dependency order, version ranges, failures isolated, no autorun race.
  - title: Secure by default
    details: Typed and bounded network messages, rate limits and privileges checked before your handler, no ReadTable, settings validated by schemas, the server always decides.
  - title: Settings, translations, permissions
    details: Settings saved and replicated, a generated settings hub, player preferences, plurals in every language, CAMI when an admin mod is present.
  - title: Native UI kit
    details: Themes generated from one accent color, scaled fonts, icons, rounded shapes, 24 components, charts, toasts, a command palette.
  - title: HTML UI kit
    details: Preact apps on GMod's Chromium with a validated bridge, a strict CSP, native avatars and models inside the page, a dev server with live reload.
  - title: Gameplay tools and packs
    details: Zones, per-player state with visibility rules, hold-to-interact, synced clocks, 3D2D, cameras; items and inventories, DarkRP and vehicle integrations, weapon and entity bases, screens on entities.
---
