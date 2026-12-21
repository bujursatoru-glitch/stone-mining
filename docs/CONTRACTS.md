# STONE MINING — Module Contracts (read before changing code)

Stack: HTML5 + ES modules + Canvas 2D, **no dependencies, no bundler**. Runs as a static
site (`node tools/serve.mjs` → http://localhost:8080). Must also run inside a sandboxed
claude.ai artifact: **no remote images/fetch**, no `alert/confirm/prompt`, no service
workers, no downloads except via the `downloads` capability. Everything visual is painted
in code (src/art) and baked into atlas canvases at runtime. Audio is synthesized (Web Audio).

Default language **Indonesian** (`id`), English (`en`) optional. Every player-visible string
goes through `t('key')` (src/i18n) or inline bilingual data `{id, en}` read with `tr(obj)`.

## 1. Global context
`import { G } from 'src/G.js'` — read members at call time, never at import time.
`G.state` (save data, shape in src/save/schema.js `newGame`), `G.zone`, `G.player`, `G.camera`,
`G.input`, `G.audio`, `G.ui`, `G.particles`, `G.lighting`, `G.weather`, `G.fx`, `G.atlas`,
`G.settings`, `G.systems.<id>`, `G.inventory`, `G.mode` ('menu'|'play'|'cinematic'|'loading'),
`G.paused` (a pausing UI screen is open), `G.hitstop` (frames of impact freeze).

Fixed-step loop 60 Hz (`src/core/loop.js`): `update(dt)` with dt = 1/60; rendering interpolates.
Never allocate per frame in hot paths (reuse arrays/objects; use `core/pool.js`).

## 2. Events (`src/core/events.js`)
`events.on(name, fn)` / `events.emit(name, payload)`. Canonical events:
- `item:gained {id,q,source}` · `item:lost {id,q,reason}` · `inventory:full {id,left}` · `inventory:changed`
- `coins:changed {delta,total,reason}` · `sell {id,q,coins}` · `buy {id,q,coins}`
- `node:hit {node,dmg}` · `node:broken {node,ore,drops}` · `ore:discovered {id,rarity,first}`
- `zone:enter {zone,from,id}` · `zone:leave {from,to}` · `mine:floor {zone,floor}`
- `upgrade:done {key,level}` · `craft:done {recipe,q}` · `smelt:done {id,q}`
- `quest:start|progress|complete {id}` · `flag {name,value}` · `story:chapter {n}`
- `day:start {day}` · `time:hour {hour}` · `sleep` · `weather {kind}`
- `player:hurt {dmg}` · `player:dying` · `player:defeated` · `monster:killed {id,x,y}` · `boss:start|defeated {id}`
- `crop:planted|harvested {id,quality}` · `animal:product {id}` · `pet:adopted {id}`
- `save:start|done|error` · `save:prepare {reason}` (fired before every snapshot, including the artifact hot-reload one: flush transient world state such as ground drops into `G.state`; no UI) · `ui:open|close {id}` · `cinematic:start|end {id}` · `game:start {isNew}`

## 3. Rendering & art
- Tile = 16 px. World coords in px. **Entity/prop anchor = feet (bottom-centre).**
- Low-res view (~240–270 px tall), integer-scaled (src/platform/display.js).
- `registerBaker(group, A => { A.add(name, pixelCanvasOrCanvas, {ox, oy}) })` (src/render/atlas.js).
  Boot groups: `ui, items, chars, portraits, nodes, farm, creatures, fx, props:common`.
  Zone groups `zone:<style>` load on travel and are **freed** when leaving.
- Draw with `atlas.draw(ctx, name, x, y, {flip, alpha})`. Missing sprites draw magenta + log once.
- Paint with `PixelCanvas` (src/art/pixel.js): `set, rect, line, ellipse, poly, paint(fn), dither, stamp(rows, pal), outline(c), draw(other), wset (wrapped)`.
  Colors from `src/art/palette.js` (`P.<ramp>[i]`, dark→light, hue-shifted). Rarity colors `RARITY`.
- Style rules: crisp 1px pixels (no anti-aliasing), **coloured outlines** (darkest ramp tone, never pure
  black except `P.ink`), top-left light, 3–4 tone shading per material, hue-shift shadows to violet and
  highlights to warm. Characters chibi-anime (big head, 2px eyes with highlight). Consistent density:
  1 game px everywhere (never scale sprites).
- **Sprite names**
  | kind | name | anchor |
  |---|---|---|
  | terrain base | `tv:<terrain>:<v>` (auto, from defineTerrain) | top-left |
  | liquid frame | `tl:<terrain>:<f>` (auto) | top-left |
  | prop | `p:<id>` · variants `p:<id>:<v>` · anim frames `<name>.f<n>` | feet |
  | character | `c:<charId>:<anim>:<d|u|s>:<frame>` (s = side facing right) | feet |
  | held tool | drawn by the rig (`drawChar` opts.tool: `pickaxe_0..5`, `sword_0..4`, `hoe_0..2`, `can_0..2`) | — |
  | portrait | `por:<npcId>:<neutral|happy|sad|surprised|angry|worried>` 48×48 | top-left |
  | ore node rock | `n:<style>:<v>` (v 0..2, 16×20) · ore overlay `no:<oreId>` · cracks `nc:1`, `nc:2` | feet |
  | item icon | `i:<itemId>` 16×16 | centre (8,8) |
  | crop | `cr:<cropId>:<stage>` (stage 0..n, last = ripe) · soil wet overlay `cr:wet` | feet |
  | monster | `m:<id>:<anim>:<d|u|s>:<f>` (anims idle 4, move 4, attack 4, hurt 2, die 5) | feet |
  | boss | `b:<id>:<anim>:<f>` | feet |
  | pet/animal | `a:<id>:<anim>:<d|u|s>:<f>` (idle 4, walk 4, sit 2, sleep 2, eat 4, happy 4) | feet |
  | fx | `fx:<name>:<f>` (slash arcs, impact stars, sparkles, splash, poof, glint) | centre |
  | ui | `ui:<name>` (9-slice frames, icons, logo `ui:logo`) | top-left |
- Terrain: `defineTerrain({ id:'<zone>.<name>', priority, variants:[{w, paint(p,{v,frame})}], edge:{depth,jitter,rim,rim2,shadow,fringe,fringeDensity}, liquid:{frames,fps,shore:{color,width}}, wall:{top,face,faceVariants,rim,rimDark,base,sideLight,capH}, step, tillable, dust })`
  then `registerBaker('zone:<style>', A => bakeTerrains(A, TERRAINS))`. Painters MUST be seamless
  (use `fbm(..., {period:16})`, `p.wset`). Avoid strong periodic shapes (diamond/grid artefacts);
  scatter details by `hash2`. Higher priority overlays its organic edge onto lower; walls get
  auto rims/faces; liquids animate under the ground chunk. Reference: `src/art/tiles/greenhaven.js`.
  Every mine zone also defines `<style>.floor` (+ variants) and `<style>.wall` for its cave floors.
- Lighting reads `zone.lights` (from prop `light`) + any entity with `e.light = {r, color, intensity, flicker}`.
- Particles: `G.particles.emit(type, x, y, opts)` types: `chips{color,n}` `dust` `spark` `sparkle{color}`
  `leaf` `petal` `snow` `ember` `firefly` `magic{color}` `smoke` `splash` `coin` `glint{color}` `ring{color}`
  `debris{colors,n}`; `G.particles.popup(text, x, y, color)` floating numbers/labels.
- Post: `G.fx.flash(color, seconds)`, `G.camera.shake(0..1)` (respects setting), `G.hitstop = frames`.

## 4. World
- Map def (src/world/maps/<id>.js, default export object or `state => object`):
  `{ id, style, parent?, w, h, rows:[strings], key:{char: terrainLocalName}, props:[[type,tx,ty,{v,flip,dx,dy,to,at,...}]],
     spawns:{default:[tx,ty], <name>:[tx,ty]}, warps:[{x,y,w,h,to,at}], nodes:[[oreId,tx,ty]], npcs:[[id,tx,ty]],
     dark, ambient, voidColor, tint, music, ambience, weather:true|false, farm:{x,y,w,h}, facing }`
  Terrain local names resolve to `<style>.<name>`; use full `zone.name` to borrow another set.
- Mines: `mine:<zone>:<floor>` generated by `src/world/mapgen/minefloor.js generateFloor(zone, floor, seed)` → same def
  shape + `nodes`, `monsters:[[id,tx,ty]]`, `boss`, `ladderDown:[tx,ty]`, `lift:[tx,ty]|null`. Deterministic per seed.
  Every floor must be fully traversable from the arrival point to the exit (tested).
- `travel(id, at)` (src/world/world.js) loads art, builds `Zone`, runs `registerSpawner(fn(zone, ctx))` callbacks.
- `Zone`: `tDef(tx,ty)`, `setTerrain(tx,ty,name)` (rebakes chunk), `solidTile`, `addProp(type,tx,ty,opts)`, `removeProp`,
  `add(entity)`, `entities`, `queryStatic(x,y,w,h)`, `nearest(x,y,r,filter)`, `lights`.
- Entities extend `Entity` (src/world/entities/entity.js): `update(dt)`, `draw(ctx,x,y)` (x,y interpolated feet),
  `body {w,h}` feet box, `solid`, `shadow`, optional `interact(player)` + `promptKey`, `light`.
- Collision: `moveBody(zone, e, dx, dy)` (src/world/collision.js).

## 5. Player & actions
`Player` (src/world/entities/player.js) runs the animation state machine. Systems add
context actions with `registerAction({ id, priority, test(player, aim)->target, anim, tool, stamina, speed, impact, start, end })`
(src/systems/actions.js). The `impact` animation event triggers the gameplay effect (and SFX), so
animation, sound and logic stay in sync. Prop interactions: `onInteract(key, (player, prop) => …)`
(src/systems/interact.js). Animation frame counts/events: src/anim/defs.js (the rig must match).

## 6. Systems (src/systems/*.js, default export `{ id, init(), start(state,{isNew}), update(dt) }`)
| id | owns | public API (on the default export) |
|---|---|---|
| inventory | bag slots + key items | `G.inventory.add(id,q)→added` `remove(id,q)→bool` `removeMany(req)` `count` `has` `missing` `space` `sort` `swap` `toggleKeep` `resize` `takeFromSlot` |
| economy | coins, selling, shops, weekly demand | `addCoins(n,reason)` `spendCoins(n,reason)→bool` `price(id)` `sellSlot(i,q)` `sellItem(id,q)` `sellAllUnkept()` `buy(shopId,itemId,q)→bool` `shop(shopId)→[{id,price,stock}]` `nextRefreshDay()` |
| mining | nodes, drops, pickups, mine floors, lift | `registerAction('mine')`, node/pickup entities, `enterMine(zone,floor)`, `descend()`, `liftFloors(zone)` |
| upgrades | tool & facility levels | `level(key)` `stat(key,name)` `next(key)` `canUpgrade(key)→{ok,missing}` `upgrade(key)→bool` `bonus(name)` |
| crafting | furnace jobs, workshop & kitchen recipes | `recipes(station)` `canCraft(id)` `craft(id,q)` `furnaceJobs()` `startSmelt(recipe,q)` `collect()` |
| collection | ore book, museum | `discover(id,ctx)` `entry(id)` `donate(id)` `progress()` |
| time | clock/day/season/weather | `now()→{day,min,hour,season,year,weekday}` `daylight()→0..1` `isNight()` `sleep()` `advance(minutes)` |
| farming | soil, crops, sprinklers, greenhouse | actions till/water/plant/harvest |
| animals / pets | coop/barn animals, companion pet | entities + interactions |
| npcs | NPC entities, schedules, gifts, hearts | `talk(id)` `hearts(id)` |
| quests | main/side/daily quests, flags | `flag(name)` `setFlag(name,v)` `active()` `track(id)` `progress(id)` |
| story | dialogue + cinematics | `say(npcId, lines, opts)→Promise` `play(sceneId)→Promise` `scenes()` |
| combat | sword, monsters, bosses, defeat | `attack(player, heavy)` `defense()` |
| mine-events | Meteor Shower, Crystal Bloom, Rich Vein Day, Forgotten Cache | `today()` |
| achievements, metrics | titles; local-only metrics (no tracking) | |
Transactions: wrap multi-step changes in `G.txLock++ … G.txLock--` so autosave never captures half a purchase.
Balancing numbers live in src/data/* (never hard-code prices/stats in system code).

## 7. UI (DOM over the canvas; src/ui)
`registerScreen({ id, pause, modal, build(params)->Element, onOpen, onClose, update(dt,el), onKey(e), onBack })`,
`G.ui.open(id, params)`, `close`, `back`, `toggle`, `toast(text,{icon,rarity,ms,kind})`, `dialog({title,body,actions})→Promise`,
`fade(0|1,ms)`, `loading(on)`, `prompt(target)`. Helper `h(tag, attrs, ...children)`.
Screen ids: `mainmenu pause inventory map journal settings shop upgrade crafting storage dialogue discovery saveslots credits lift travel board sleep`.
Rules: touch targets ≥44 px, works with mouse/keyboard (focus, Enter/Esc) and touch; no decorative non-functional
buttons; every action gives feedback (toast/sound/animation); confirm destructive or valuable actions (selling rare+,
deleting saves). Item icons in DOM: `<img src={G.atlas.dataURL('i:'+id, 3)}>` with `image-rendering: pixelated`.
Rarity frames use `--r-<rarity>` colours AND a shape/label (colour-blind safe).

## 8. Audio (src/audio)
`G.audio.sfx(name, {x,y,vol,pitch})`, `music(track)`, `ambience(name)`, `stinger(name)`, `unlock()` (first click).
SFX names: `pick_stone pick_metal pick_gem rock_break ore_break_rare pickup pickup_rare coin sell buy upgrade anvil
ui_click ui_hover ui_open ui_close ui_error ui_tab step_grass step_dirt step_stone step_sand step_snow step_wood step_water
dodge whoosh hit hurt monster_hit monster_die slime bat growl boss_roar door ladder lift splash till water_can plant
harvest eat sleep discover_rare discover_epic discover_legendary discover_mythic quest_done level_up save chest_open
furnace craft blast cluck moo meow bark`.
Music: `title village farm forest mine mine_deep cave desert snow biolum cosmic ancient boss cinematic night`.
Ambience: `village forest lava wind blizzard drips hum pulse rain night`.

## 9. Save
`G.state` is the single source of truth (schema v1 in src/save/schema.js; add fields there with defaults and a
validator rule — never rename existing keys; bump `SAVE_VERSION` + add a migration when a shape changes).
`G.systems.save.autosave(reason)`; manager writes atomically with backup (src/save/manager.js).

## 10. Testing
- Unit: `node --test tests/unit/*.test.mjs` (pure logic modules must not touch DOM at import time).
- Visual: `node tools/serve.mjs &` then `node tools/shot.mjs qa/x.png --new` or `--url="http://localhost:8080/?dev=mosslight"`;
  sprite sheets: `node tools/sheets.mjs qa/s.png --group=zone:mosslight --zoom=3`. Look at the PNGs (Read tool) and iterate.
- `window.__SM` exposes G for tests. Zero console errors is a requirement.

## 11. World graph & progression hooks
- Greenhaven (village + homestead + old quarry with Mara's sealed lift) is the hub. Zone hubs: `greenhaven`,
  `home` (player house interior), `mosslight`, `emberdeep` (underground cavern camp reached by the repaired Greenhaven
  lift), `sunscar`, `frostglass`, `verdant` (underground garden reached through Mosslight once the pump drains the
  flooded shaft), `starfall`, `veinbelow` (ancient city behind the ancient gate in Emberdeep).
- Every hub has spawns `default` and `cart` (cart station arrival) and a mine entrance (except `home`).
  Greenhaven cart station fast-travels to unlocked hubs (screen `travel`). Mines: `mine:<zone>:<floor>`.
- Unlock flags (set by quests/interactions; checked by `src/systems/unlock.js`): `bridge_repaired` (Mosslight),
  `lift_repaired` + lantern ≥1 (Emberdeep), `cartographer_done` (Sunscar), `cold_gear_owned` (Frostglass),
  `pump_restored` (Verdant), `observatory_decoded` (Starfall), `chapter7_done` (Vein Below). Maps are functions of
  state where props depend on flags (e.g. `bridge_broken` vs `bridge`).
- Interaction handler ownership: mining+economy = `bin shop furnace workshop kitchen storage chest lift ladder_down
  ladder_up mine_entrance travel museum dig`; life = `door npc_home greenhouse coop barn forage mail bed well machine`;
  story = `lore sign bridge pump observatory gate altar board`.
- NPC talk: NPC entity `interact()` → `G.systems.story.npcTalk(npcId)` (story decides lines from quests/flags/hearts);
  gifting through `G.systems.npcs.gift(npcId, itemId)`.

## 12. Ownership (parallel build — edit ONLY files you own; create new files freely inside your area)
| area | files |
|---|---|
| Engine/foundation (integrator) | src/main.js, src/G.js, src/core/*, src/render/{atlas,chunks,terrain-bake,renderer,camera}.js, src/world/{zone,world,collision,terrain}.js, src/world/entities/{entity,player}.js, src/save/*, src/platform/*, src/ui/ui.js, src/systems/{index,actions,interact,inventory,save,unlock}.js, src/data/{balance,items,ores,tools,zones,props,settings}.js, src/i18n/{i18n.js,strings/core.js}, docs/* |
| ART greenhaven | src/art/tiles/greenhaven.js, src/art/zones/greenhaven.js, src/data/props/greenhaven.js |
| ART buildings | src/art/objects/buildings.js, src/data/props/buildings.js |
| ART mosslight+verdant | src/art/tiles/{mosslight,verdant}.js, src/art/zones/{mosslight,verdant}.js, src/data/props/{mosslight,verdant}.js |
| ART emberdeep+veinbelow+starfall | tiles/zones/props for those three |
| ART sunscar+frostglass | tiles/zones/props for those two |
| ART common | src/art/objects/{common,nodes,crops}.js, src/art/fx.js, src/data/props/common.js |
| ART characters | src/art/characters/* |
| ART creatures | src/art/creatures/* |
| ART icons+ui | src/art/icons.js, src/art/ui.js |
| MAPS | src/world/maps/*, src/world/mapgen/*, src/i18n/strings/zones.js, tests/unit/mapgen.test.mjs |
| SYS mining/economy | src/systems/{mining,economy,upgrades,crafting,collection,mine-events}.js, src/world/entities/{node,pickup}.js, src/data/{shops,recipes}.js, src/i18n/strings/systems.js, tests/unit/{economy,upgrades,crafting,drops}.test.mjs |
| SYS life | src/systems/{time,farming,animals,pets,npcs}.js, src/world/entities/{npc,pet,animal,crop,placeable}.js, src/data/{crops,npcs,schedules}.js, src/i18n/strings/life.js, tests/unit/{time,farming}.test.mjs |
| SYS story | src/systems/{quests,story,achievements,metrics}.js, src/cinematic/*, src/data/{quests,cinematics,achievements}.js, src/ui/screens/dialogue.js, src/i18n/strings/{story,dialogue,quests,tutorial}.js, tests/unit/quests.test.mjs |
| SYS combat | src/systems/combat.js, src/world/entities/{monster,boss,projectile}.js, src/data/enemies.js, src/i18n/strings/combat.js |
| UI shell | css/ui.css, src/ui/hud.js, src/ui/menu-scene.js, src/ui/screens/{mainmenu,pause,settings,saveslots,credits}.js, src/platform/input/touch.js, src/i18n/strings/menu.js |
| UI screens | css/screens.css, src/ui/screens/{inventory,shop,upgrade,crafting,storage,map,journal,board,lift,travel,sleep,discovery}.js, src/ui/components.js, src/i18n/strings/ui.js |
| AUDIO | src/audio/* |
| FX | src/render/{lighting,particles,weather,postfx}.js |
Systems must not edit src/save/schema.js: initialise your own sub-objects lazily in `start()` (`state.farm ??= …`) and
read defensively. Unknown keys survive validation.

## 13. Terrain local names per style (art defines them; maps use them in `key`)
- greenhaven: water, grass, dirt, path, cobble, soil (tillable), sand, cliff (wall), floor (cave), wall (cave), planks (interior floor), housewall (interior wall)
- mosslight: grass, moss, dirt, path, water, cliff, floor, wall
- emberdeep: ash, rock, path, lava (liquid, hazard), cliff, floor, wall
- sunscar: sand, dune, hardpan, rock, path, oasis_water, quicksand (slows), cliff, floor, wall
- frostglass: snow, ice (slippery), packed_snow, rock, water, cliff, floor, wall
- verdant: moss, loam, water, path, crystal_floor, cliff, floor, wall
- starfall: regolith, glassed, path, starwater, cliff, floor, wall
- veinbelow: tiles, rubble, vein, abyss (void-like liquid, solid), wall, floor
Mine floors use `<style>.floor`/`<style>.wall` (+ optional extra floor names). Terrain `step` ∈ grass|dirt|stone|sand|snow|wood|water.
Map `home` (player house interior) uses style `greenhaven` with `planks`/`housewall`.
Buildings painted in src/art/objects/buildings.js register into the group of the zone where the prop is defined
(greenhaven buildings → 'zone:greenhaven'). Zone-specific small structures (tent, cabin_snow, dig_camp, mara_camp) are painted by
that zone's art module.

## 14. Settings, UI shell hooks, icons
- Settings live in `G.settings` (src/data/settings.js `DEFAULT_SETTINGS`: lang, graphics 'low'|'medium'|'high', fpsCap 30|60,
  showFps, pixelZoom, master/music/sfx/ambience/ui volumes 0..1, audioVoices, screenShake, vibration, textSize, uiScale,
  autoRun, smartTool, reduceMotion, colorblindLabels, tapToMove, keys, touch). Change them ONLY with
  `setSetting(key, value)` → persists + emits `settings:changed {key,value}`. Listeners: main.js (lang, pixelZoom,
  uiScale/textSize/reduceMotion → CSS vars `--ui-scale`, `--text-scale`, class `reduce-motion` on <html>), audio (volumes,
  voices), FX/particles/lighting/weather (graphics), input (keys), touch (touch).
- Language change: `setLang` notifies `onLang(fn)` listeners. Open screens should rebuild (UI router offers `G.ui.refresh()`
  if implemented by the UI shell owner; otherwise close/reopen) and the HUD re-renders its labels.
- `src/art/ui.js` may export `installUiCss(atlas)`; main.js calls it after boot art. Use it to publish 9-slice frame
  images as CSS custom properties (e.g. `--img-frame-wood: url(data:...)`) via `atlas.dataURL(name, scale)`.
- Icon sprite names (ART icons agent): items `i:<itemId>` (all ids in src/data/items.js), tools `t:<toolKey>:<level>`
  (keys of TOOLS in src/data/tools.js, each level), facilities `f:<facKey>:<level>`, UI glyphs `ui:<name>`:
  heart, heart_half, heart_empty, stamina, coin, clock, day, night, sun, cloud, rain, storm, snow, fog, wind, season_0..3,
  bag, map, journal, settings, quest, pin, lock, check, cross, star, star_empty, arrow_up, arrow_down, arrow_left,
  arrow_right, plus, minus, sort, filter, trash, keep, sell, buy, upgrade, hammer, flame, gift, paw, leaf, gem, pickaxe,
  sword, shield, boot, lantern, save, cloud_ok, cloud_off, sound, music, vibrate, globe, gamepad, keyboard, touch,
  rarity_<rarity> (shape badge per rarity for colour-blind safety), logo (title logo, large), frame_wood, frame_parch,
  frame_slate, frame_gold (9-slice, 3px corners at 1x), slot, slot_sel, btn, btn_pressed, bar_bg, bar_hp, bar_st.
- UI component helpers (UI screens A owns `src/ui/components.js`; others may import):
  `itemIcon(id, scale=3)→<img>`, `itemSlot(slot|null, {onClick, selected, showQty})→Element`, `rarityBadge(rarity)`,
  `tooltip(el, contentFn)`, `costList(req:{id:q}|[[id,q]], {coins})→Element` (marks missing in red with icon),
  `tabs([{id,label,icon}], onChange)`, `confirm({title, body, okLabel, danger})→Promise<bool>` (wraps G.ui.dialog),
  `statRow(label, from, to)` (old→new comparison), `qtyPicker(max)→Promise<number|null>`.
- Player appearance: the rig bakes `c:player:*` frames for `state.player.look`; ART characters exports
  `bakePlayerLook(look)` from src/art/characters/rig.js (call on game start and when the look changes).
- Cloud save docs: `data/users/<uid>/save_slot<N>` (writes serialized per doc).

## 15. Engine additions
- `warps:[{x,y,w,h,to,at}]` are in **tiles**; walking into one calls `G.world.tryWarp(w)` → travel, or (zone locked) a toast
  listing unmet requirements + push-back. Put edge warps 1 tile inside the map border. Door-like transitions to interiors
  use prop interactions (`door` handler, owned by life) calling `G.world.travel('home', 'door')`.
- `G.world = { travel, tryWarp, loadDef, isTraveling }`. Event `game:prestart {state,isNew}` fires before the first travel
  of a session (bake the player look here). Spawners: `registerSpawner((zone, {from, reason}) => …, order)` in
  src/world/world.js — mining spawns `def.nodes` + pickups, life spawns `def.npcs`, animals, pets, crops; combat spawns
  `def.monsters` + `def.boss`. Each system keeps its own persistent per-zone state in `G.state`.
- Dev/QA: `?dev=<zoneId|mine:zone:floor|sampler:<style>[:common]>` boots a throwaway game there (slot 9, all zones unlocked).

## 16. Creature animation contract
- Monsters `m:<id>:<anim>:<d|u|s>:<f>`: idle 4, move 4, attack 4 (impact on frame 2), hurt 2, die 5. Flying/round monsters may
  reuse the same frames for d/u/s but every name must exist (bake aliases).
- Bosses `b:<id>:<anim>:<f>` (single facing, may be flipped): idle 4, move 6, slam 8 (impact frame 5), sweep 6 (impact 3),
  summon 6, hurt 2, die 8, intro 8, enrage 4. Boss sprites up to 64×64.
- Pets/animals `a:<id>:<anim>:<d|u|s>:<f>`: idle 4, walk 4, sit 2, sleep 2, eat 4, happy 4 (+ animals: produce 2).
  Variants (coat colours) as `<id>` suffixes, e.g. `cat_ginger`, `dog_brown`; list them in an exported `PET_VARIANTS`.
- Prop placement opts are stored on the prop (`prop.opts`): maps pass e.g. `['mine_entrance', 40, 12, {to:'mine:greenhaven:1'}]`,
  `['door' prop.., {to:'home', at:'door'}]`, `['sign', x, y, {text:'sign.village_square'}]`, `['chest', x, y, {id:'gh_chest_1', loot:[[id,q]]}]`.
