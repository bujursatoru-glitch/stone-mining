// Central tuning values. Gameplay code must read numbers from here or other data files.
export const BALANCE = {
  walkSpeed: 72, runSpeed: 112, accel: 950, friction: 1250,
  reach: 26,                          // px from feet for tool use / interaction
  staminaRegen: 5, staminaRegenMove: 1.6, dodgeStamina: 6,
  start: { hp: 30, st: 60, coins: 50 },
  // world time: in-game minutes; day runs 06:00 -> 02:00 (next day)
  dayStartMin: 360, dayEndMin: 1560, realSecondsPerGameMinute: 0.7,
  seasonDays: 28, seasons: ['spring', 'summer', 'autumn', 'winter'],
  liftEvery: 5,                       // mine checkpoint every N floors
  nodeRespawnDays: 1,                 // surface quarry nodes respawn daily
  demandRange: 0.15,                  // weekly price swing (+/-)
  inventoryFullCooldown: 2.5,         // seconds between "bag full" toasts
  mythicPityRolls: 1200,              // rare protection: after N mythic-eligible rolls without one, chance ramps
  defeatCoinLossPct: 0,               // the PRD asks for non-punitive defeat; keep 0
};
