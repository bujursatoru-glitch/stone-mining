// Context-action registry. Systems register what the "Use" button can do; the
// player controller picks the first action whose test() passes for the aimed target.
//
// registerAction({
//   id: 'mine', priority: 50,
//   test(player, aim) -> target|null      // aim = {tx, ty, x, y, entity}
//   anim: 'mine' | (player, target) => animName,
//   stamina: 2,                           // cost charged at impact
//   tool: 'pickaxe',                      // which tool sprite the rig shows
//   speed(player) -> animation speed multiplier (tool tier etc.),
//   impact(player, target)                // fired on the 'impact' animation event
//   start(player, target), end(player, target)
// })
const actions = [];
export function registerAction(a) { actions.push({ priority: 0, stamina: 0, ...a }); actions.sort((x, y) => y.priority - x.priority); }
export function findAction(player, aim) {
  for (const a of actions) { try { const t = a.test(player, aim); if (t) return { action: a, target: t }; } catch (e) { console.error(e); } }
  return null;
}
export const allActions = () => actions;
