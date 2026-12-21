// STONE MINING master palette. All art should draw from these ramps (dark -> light)
// so every zone, character and icon shares one visual identity.
// Shadows drift toward violet, highlights toward warm yellow (hue-shifting).
export const P = {
  ink:      '#1a1420',   // darkest outline / deep shadow (never pure black)
  inkSoft:  '#2a2030',
  white:    '#fff8ee',   // warm white highlight
  earth:  ['#2b1d1a', '#4a2f25', '#6e4632', '#946140', '#b9845a', '#d9ad7c', '#f0d3a4'],
  grass:  ['#14261f', '#1f3d2b', '#2f5a30', '#467a36', '#66983f', '#8fb64f', '#bfd46e'],
  leaf:   ['#102422', '#1b3a30', '#2a5638', '#3e7440', '#5c9447', '#86b552', '#b8d873'],
  moss:   ['#122420', '#1d3a2e', '#2b5a3c', '#3f7d4a', '#5aa05a', '#8cc870'],
  autumn: ['#3a1a14', '#6a2c1a', '#a04a22', '#cc6e2c', '#e89a3c', '#f4c25e'],
  blossom:['#4a1f33', '#7a3350', '#b05475', '#d9809a', '#f0aebe', '#fbd7dd'],
  stone:  ['#1c1b22', '#2f2d36', '#47444f', '#635f69', '#837d85', '#a7a0a3', '#cfc7c4'],
  wood:   ['#24140f', '#3d2217', '#5c3420', '#7d4a2b', '#a0663a', '#c4894f', '#e0b073'],
  thatch: ['#3b2a14', '#5e4320', '#87632e', '#ae8840', '#cfae5e', '#ead08a'],
  water:  ['#0f2235', '#163a55', '#1f5a7a', '#2c7f99', '#47a6b5', '#7ccbc8', '#c4ece0'],
  sand:   ['#4a3420', '#7a5634', '#a7794a', '#c99d62', '#e2c184', '#f3e0ac'],
  canyon: ['#2e1414', '#5a2a1e', '#8a4228', '#b8603a', '#d98a52', '#eeb57a'],
  snow:   ['#1f2a44', '#34466a', '#52709a', '#7ea0c4', '#b4d0e4', '#e3f0f7', '#ffffff'],
  ice:    ['#14284a', '#1f4a7a', '#3577a8', '#5aa6cf', '#93d2e8', '#d4f2fa'],
  ember:  ['#2a0c0c', '#5c1410', '#9a2412', '#d44a12', '#f27d1c', '#ffb53a', '#ffe58a'],
  cave:   ['#121018', '#1f1a28', '#2e2838', '#41394d', '#574d63', '#73697e', '#958aa0'],
  crystal:['#1b1640', '#2e2a78', '#4a4fb5', '#5f86e0', '#7fc0f0', '#c2ecff'],
  biolum: ['#0c1a24', '#123040', '#1a5458', '#20867a', '#3cc0a0', '#8cf0c8'],
  cosmic: ['#0d0a1e', '#1d1640', '#35286a', '#5a3fa0', '#8f66d0', '#c9a6f2'],
  skin:   ['#3d2219', '#6b3b2a', '#a86448', '#d6906a', '#f0b98f', '#fadcc0'],
  metal:  ['#22252e', '#3c4250', '#5d6676', '#8792a2', '#b6c0cc', '#e6edf2'],
  gold:   ['#3a2508', '#6b4510', '#a8701a', '#d9a12a', '#f2cd4c', '#fff09a'],
  copper: ['#2e140c', '#5a2a16', '#8f4524', '#c0673a', '#e08f5c', '#f5b98c'],
  red:    ['#2c0e16', '#5a1626', '#962436', '#c83a44', '#e8665a', '#f8a08a'],
  blue:   ['#101a38', '#1c2f66', '#2c4c98', '#4271c4', '#6c9ce0', '#a8ccf4'],
  green:  ['#0e2618', '#174226', '#246436', '#358a46', '#58b060', '#96d888'],
  purple: ['#1e1030', '#3a1c5a', '#5a2c88', '#8044b0', '#a86ad4', '#d4a6f0'],
  yellow: ['#3a2a08', '#6a5010', '#a8841c', '#d8b42c', '#f2dc54', '#fff4a0'],
  cloth:  ['#22202c', '#3a3648', '#565066', '#787086', '#9c94a8', '#c8c0cc'],
  parchment: ['#5c4630', '#8a6c48', '#b8966a', '#d9bf90', '#ecdcb4', '#f8f0dc'],
};
// Rarity identity (UI + effects). Color is never the only cue: see RARITY_SHAPE.
export const RARITY = {
  common:    { color: '#a7a0a3', dark: '#47444f', glow: null,      shape: 'circle'  },
  uncommon:  { color: '#66b84a', dark: '#1f4a24', glow: null,      shape: 'square'  },
  rare:      { color: '#4f8fe6', dark: '#1c2f66', glow: '#6cb0ff', shape: 'diamond' },
  epic:      { color: '#a65fe0', dark: '#3a1c5a', glow: '#c08cff', shape: 'hex'     },
  legendary: { color: '#f2b630', dark: '#6b4510', glow: '#ffd866', shape: 'star'    },
  mythic:    { color: '#ea3f7e', dark: '#5a1626', glow: '#ff6aa8', shape: 'crown'   },
};
export const RARITIES = ['common', 'uncommon', 'rare', 'epic', 'legendary', 'mythic'];
