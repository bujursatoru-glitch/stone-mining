// Gameplay systems. Each module default-exports:
//   { id, init?(), start?(state, {isNew}), update?(dt), lateUpdate?(dt) }
// Modules self-register actions (systems/actions.js), spawners (world/world.js),
// interaction handlers (systems/interact.js) and event listeners in init().
import save from './save.js';
import interact from './interact.js';
import inventory from './inventory.js';
import time from './time.js';
import mining from './mining.js';
import economy from './economy.js';
import upgrades from './upgrades.js';
import crafting from './crafting.js';
import collection from './collection.js';
import farming from './farming.js';
import animals from './animals.js';
import pets from './pets.js';
import npcs from './npcs.js';
import quests from './quests.js';
import story from './story.js';
import tutorial from './tutorial.js';
import combat from './combat.js';
import mineEvents from './mine-events.js';
import achievements from './achievements.js';
import metrics from './metrics.js';
import autoQuality from './autoquality.js';
export const SYSTEMS = [save, interact, inventory, time, mining, economy, upgrades, crafting, collection, farming, animals, pets, npcs, quests, story, tutorial, combat, mineEvents, achievements, metrics, autoQuality];
