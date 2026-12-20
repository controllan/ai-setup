# Custom content in golem plugins

Lessons from `golem-ae2lite` and `golem-luckyblocks`. Core docs stay the source
of truth: `../golem/docs/plugins.md` and `../golem/AGENTS.md`.

## Content pipeline

- `content/manifest.json` is append-only: order assigns IDs, IDs are never
  reused, renames go through `aliases`.
- `contentgen` (in core, `tools/contentgen`) emits `content/content_gen.go`,
  `packs/pack-<proto>.zip` and `content/vectors.json`:
  `go run ./tools/contentgen -manifest <repo>/content/manifest.json -out-go <repo>/content/content_gen.go -out-packs <repo>/packs -out-vectors <repo>/content/vectors.json`
  Run it from a core checkout or the module cache; commit the outputs and keep
  `-check` clean.
- Definitions map to vanilla base content: a block is a base block plus
  props/collision/model and a `display` (carrier item + `custom_model_data` +
  model); an item is a base item plus a model. There are no genuinely new
  blocks/items.
- The generated pack writes `assets/minecraft/items/<carrier>.json` as a
  `range_dispatch` on `custom_model_data` whose fallback is the vanilla model.
  Vanilla textures are never overridden; only stacks carrying the CMD show
  custom art. Keep every custom PNG in the plugin namespace.
- Placed blocks are records in chunk data under `golem:customcontent`
  (`{"x,y,z": {"def": "..."}}`) with a barrier marker as the physical block.
  Write the record before setting the marker; displays reconcile on block
  change. Track non-network (decorative) definitions too.
- The barrier is a game-master block: survival digs never break it. Listen on
  `BlockDamageEvent`, cancel, remove the record, eject contents, and
  `Block.BreakNaturally()`. Creative keeps the normal `BlockBreakEvent` path.

## Resource packs

- `server.properties` configures ONE pack per protocol
  (`resource-pack-<protocol>` + `-sha1`/`-id`). Several content plugins
  conflict unless their packs are merged or pushed separately.
- Carrier items must be unique per plugin: all definitions sharing a carrier
  share one dispatch file and CMD space. Check each plugin's
  `assets/minecraft/items/` list before choosing bases.
- Per-protocol packs normally differ only in `pack.mcmeta`'s `pack_format`.
  Rewriting one with
  `supported_formats: {min_inclusive, max_inclusive}` gives a universal pack
  that works on every client protocol - no protocol accessor needed.
- A plugin can host and push its own pack: `Player.SendResourcePack(id, url,
  sha1, required, prompt)` on join, with `packs.json`
  (`serve.bind`/`serve.public_url`) starting an HTTP host for the embedded
  pack. Forward the port to a reachable address. Several plugins can each
  push their own pack.

## Data-driven tables

- JSON tables via `//go:embed`, overridable from
  `<plugin data dir>/tables/*.json` (sorted, later wins).
- Compile ONCE at `Enable`: resolve names, build closures, turn weights into a
  cumulative array. Rolls become `sort.SearchInts`: O(log n), zero
  allocations. Never parse strings at event time.
- Validate every name at load and add a test that walks all tables, so typos
  fail tests instead of gameplay.

## Recipes

- `Server.Recipes().Add(recipe)` at Enable; the key namespace must be the
  plugin name. Results are full `ItemStack`s, so they can carry components and
  custom-content definitions.
- Ingredients match vanilla registry items only. Custom items cannot be
  ingredients; use a plugin-managed machine menu for custom-input crafting.

## Item stack gotchas

- `attribute_modifiers` is a LIST:
  `[{type:"attack_damage",amount:4.0,id:"ns:mod",operation:"add_value",slot:"mainhand"}]`,
  not `{modifiers:[...]}`.
- `potion_contents` SNBT `{potion:"minecraft:swiftness"}`; skull profiles via
  `ItemPatch.Profile`.
- Slot counts cap at 99: put larger totals in lore.
- `World.Spawn` cannot set a FallingBlock's state reliably. Dispatch
  `summon falling_block x y z {BlockState:{Name:"..."}}` through
  `Server.Dispatch(Server.Console(), line)` for an exact block.
- Entity names: `SetCustomName` + `SetNameVisible`. Mounts: `AddPassenger`.
  Villager offers: `Villager.SetTrades`. Boss buffs: `LivingEntity.AddEffect`.

## Client limits

- `mob_effect`, `entity_type` and `item` are built-in client registries: no new
  ones server-side without a client mod. Map to vanilla (configured mobs,
  vanilla effects, base items/blocks).
- Enchantments ARE synced: a data pack or core extension can add them.

## Reference content

- Third-party packs may be All Rights Reserved. Read them for behaviour only,
  reimplement in Go, and keep original names, textures and structures.

## World generators

- Implement `plugin.GeneratorProvider` (`Generator(world, id)`) and pass
  `WorldOptions.Generator` to `Server.CreateWorld`; no Multiverse needed.
- `Generate(ChunkWriter, Random)` builds terrain per chunk deterministically,
  `Populate` decorates, `SpawnPoint` places the spawn.
- Decorate lazy chunks on `ChunkLoadEvent` (check the world key) and guard with
  `placedAt` so reloads do not duplicate.
