// Imports every art module so their bakers register with the atlas.
// Groups loaded at boot: ui, items, chars, portraits, nodes, farm, creatures, fx, props:common.
// Zone groups ('zone:<style>') load on travel and are freed when leaving.
import './tiles/greenhaven.js';
import './tiles/mosslight.js';
import './tiles/emberdeep.js';
import './tiles/sunscar.js';
import './tiles/frostglass.js';
import './tiles/verdant.js';
import './tiles/starfall.js';
import './tiles/veinbelow.js';
import './zones/greenhaven.js';
import './zones/mosslight.js';
import './zones/emberdeep.js';
import './zones/sunscar.js';
import './zones/frostglass.js';
import './zones/verdant.js';
import './zones/starfall.js';
import './zones/veinbelow.js';
import './objects/common.js';
import './objects/buildings.js';
import './objects/nodes.js';
import './objects/crops.js';
import './characters/rig.js';
import './characters/portraits.js';
import './creatures/pets.js';
import './creatures/animals.js';
import './creatures/monsters.js';
import './creatures/bosses.js';
import './icons.js';
import './fx.js';
import './ui.js';
export const BOOT_GROUPS = ['ui', 'items', 'chars', 'portraits', 'nodes', 'farm', 'creatures', 'fx', 'props:common'];
