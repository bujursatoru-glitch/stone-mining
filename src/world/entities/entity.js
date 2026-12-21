// Base entity. Position (x, y) is the FEET anchor in world pixels.
// The zone stores px/py before each update for render interpolation.
let NEXT_ID = 1;
export class Entity {
  constructor(x = 0, y = 0) {
    this.id = NEXT_ID++; this.kind = 'entity';
    this.x = x; this.y = y; this.px = x; this.py = y; this.ix = x; this.iy = y;
    this.vx = 0; this.vy = 0; this.alive = true; this.hidden = false;
    this.solid = false; this.body = { w: 10, h: 6 }; this.shadow = 'sm'; this.sortBias = 0;
    this.zone = null; this.interactive = false; this.flash = 0;
  }
  update(dt) {}
  draw(ctx, x, y) {}
  // interact(player) {}            // define to make the entity interactable
  // promptKey: i18n key shown in the interaction prompt (e.g. 'prompt.talk')
  destroy() { this.alive = false; }
}
