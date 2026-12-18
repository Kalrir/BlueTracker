--[[
* Blue Magic spell database for Codex's Blue Mage module (HorizonXI).
*
* Source of truth: the HorizonXI wiki, which is a 75-era + "Era+" server
* and differs from retail in a number of places:
*   - https://horizonffxi.wiki/Blue_Magic            (spell list, level, type, trait, property)
*   - https://horizonffxi.wiki/Blue_Magic_Spell_List (MP, learn-from family, cast/recast)
*   - https://horizonffxi.wiki/Blue_Mage/Job_Traits  (trait set costs / weights)
*
* This is the set of spells learnable at level 75 and below on HorizonXI.
* Spells the wiki flags with the "HorizonXI specific changes" marker have
* hz=true, and their trait/behaviour here follows Horizon, NOT retail.
*
* Each record:
*   lvl   number  -- level the spell becomes usable / its skill req tier
*   name  string  -- exact in-game spell name (case-sensitive; matched
*                     against the "learns" chat message for auto-tracking)
*   kind  string  -- 'Phys' (physical, uses the SC property column) or
*                     'Mag' (magical/breath/heal/support)
*   elem  string  -- physical damage type (Slashing/Blunt/Piercing/H2H/Ranged)
*                     or magic element (Fire/Ice/Wind/Earth/Thunder/Water/Light/Dark)
*   role  string  -- rough purpose tag for filtering:
*                     Damage / Heal / Buff / Enfeeble / Drain / Dispel
*   trait string  -- job trait this spell contributes to when set ('None' if none)
*   prop  string  -- skillchain property (physical) or damage/effect note (magical)
*   fam   string  -- monster family the spell is learned from ('—' = not yet
*                     catalogued on the Horizon wiki at time of writing)
*   mp    number|nil -- MP cost ('?' shown when nil / not yet listed)
*   hz    bool|nil -- true if HorizonXI changes this spell vs retail
*   stats string|nil -- stats gained / lost while set (from M.STATS below)
*
* NOTE on completeness: family/MP for a handful of Lv71-75 spells and the
* Horizon-only additions (Vanity Dive, Empty Thrash, Occultation, Auroral
* Drape, Quadratic Continuum, Winds of Promyvion) were not present in the
* wiki's rendered tables at time of writing and are marked '—' / nil rather
* than guessed. Everything else is taken directly from the Horizon wiki.
--]]

local M = {}

-- lvl, name, kind, elem, role, trait, prop, fam, mp, hz
M.LIST = {
    { 1,  'Sandspin',          'Mag',  'Earth',    'Damage',   'None',                'Magical dmg (Earth)',  'Amorphs',  10 },
    { 1,  'Pollen',            'Mag',  'Light',    'Heal',     'Resist Sleep',        'Restores HP',          'Vermin',   5 },
    { 1,  'Foot Kick',         'Phys', 'Slashing', 'Damage',   'Lizard Killer',       'Detonation',           'Beasts',   5 },
    { 4,  'Power Attack',      'Phys', 'Blunt',    'Damage',   'Plantoid Killer',     'Reverberation',        'Vermin',   5 },
    { 4,  'Sprout Smack',      'Phys', 'Blunt',    'Damage',   'Beast Killer',        'Reverberation',        'Plantoids',6 },
    { 4,  'Wild Oats',         'Phys', 'Piercing', 'Damage',   'Beast Killer',        'Transfixion',          'Plantoids',9 },
    { 8,  'Cocoon',            'Mag',  'Earth',    'Buff',     'None',                'Defense +50%',         'Vermin',   10,  true },
    { 8,  'Metallic Body',     'Mag',  'Earth',    'Buff',     'Conserve MP',         'Stoneskin',            'Aquans',   19,  true },
    { 8,  'Queasyshroom',      'Phys', 'Ranged',   'Damage',   'None',                'Compression',          'Plantoids',20 },
    { 12, 'Battle Dance',      'Phys', 'Slashing', 'Damage',   'Attack Bonus',        'Impaction',            'Beastmen', 12 },
    { 12, 'Feather Storm',     'Phys', 'Ranged',   'Damage',   'Rapid Shot',          'Transfixion',          'Beastmen', 12 },
    { 12, 'Head Butt',         'Phys', 'Blunt',    'Damage',   'None',                'Impaction (Stun)',     'Beastmen', 12 },
    { 16, 'Healing Breeze',    'Mag',  'Wind',     'Heal',     'Auto Regen',          'AoE cure',             'Beasts',   55 },
    { 16, 'Helldive',          'Phys', 'Blunt',    'Damage',   'None',                'Transfixion',          'Birds',    14 },
    { 16, 'Sheep Song',        'Mag',  'Light',    'Enfeeble', 'Auto Regen',          'AoE Sleep',            'Beasts',   22 },
    { 18, 'Blastbomb',         'Mag',  'Fire',     'Damage',   'Magic Attack Bonus',  'Fire dmg (Bind)',      'Beastmen', 36,  true },
    { 18, 'Bludgeon',          'Phys', 'Blunt',    'Damage',   'Undead Killer',       'Liquefaction',         'Arcana',   18 },
    { 18, 'Cursed Sphere',     'Mag',  'Water',    'Damage',   'Magic Attack Bonus',  'Water dmg',            'Vermin',   36 },
    { 20, 'Blood Drain',       'Mag',  'Dark',     'Drain',    'Conserve MP',         'HP drain',             'Birds',    10,  true },
    { 20, 'Claw Cyclone',      'Phys', 'Slashing', 'Damage',   'Lizard Killer',       'Scission',             'Beasts',   22 },
    { 22, 'Poison Breath',     'Mag',  'Water',    'Damage',   'Clear Mind',          'Breath (Water/Poison)','Undead',   22 },
    { 24, 'Soporific',         'Mag',  'Dark',     'Enfeeble', 'Clear Mind',          'AoE Sleep',            'Plantoids',38 },
    { 26, 'Screwdriver',       'Phys', 'Piercing', 'Damage',   'Evasion Bonus',       'Transfixion/Scission', 'Aquans',   19 },
    { 28, 'Vanity Dive',       'Phys', 'Slashing', 'Damage',   'Accuracy Bonus',      'Dmg varies with TP',   'Empty',    26,  true },
    { 28, 'Bomb Toss',         'Mag',  'Fire',     'Damage',   'Magic Accuracy Bonus','Fire dmg',             'Beastmen', 42,  true },
    { 30, 'Grand Slam',        'Phys', 'Blunt',    'Damage',   'Defense Bonus',       'Induration',           'Beastmen', 22 },
    { 30, 'Wild Carrot',       'Mag',  'Light',    'Heal',     'Resist Sleep',        'Restores HP',          'Beasts',   37 },
    { 34, 'Empty Thrash',      'Phys', 'Slashing', 'Damage',   'Max HP Boost',        'Unconfirmed',          'Empty',    41,  true },
    { 32, 'Chaotic Eye',       'Mag',  'Wind',     'Enfeeble', 'Conserve MP',         'Silence',              'Beasts',   13 },
    { 32, 'Sound Blast',       'Mag',  'Fire',     'Enfeeble', 'Magic Attack Bonus',  'INT down',             'Birds',    25 },
    { 34, 'Death Ray',         'Mag',  'Dark',     'Damage',   'None',                'Dark dmg',             'Amorphs',  49 },
    { 34, 'Smite of Rage',     'Phys', 'Slashing', 'Damage',   'Undead Killer',       'Detonation',           'Arcana',   25 },
    { 35, 'Howl',            'Mag', 'Fire',    'Buff',    'None',               'Attack up',           'Demons',       15,  true },
    { 36, 'Digest',            'Mag',  'Dark',     'Drain',    'Conserve MP',         'HP drain',             'Amorphs',  20,  true },
    { 36, 'Pinecone Bomb',     'Phys', 'Ranged',   'Damage',   'None',                'Liquefaction (Sleep)', 'Plantoids',43 },
    { 38, 'Occultation',       'Mag',  'Wind',     'Buff',     'Evasion Bonus',       'None',                 'Empty',    28,  true },
    { 38, 'Blank Gaze',        'Mag',  'Light',    'Dispel',   'Magic Attack Bonus',  'Dispel',               'Beasts',   25,  true },
    { 38, 'Jet Stream',        'Phys', 'Blunt',    'Damage',   'Rapid Shot',          'Impaction',            'Birds',    42 },
    { 38, 'Uppercut',          'Phys', 'Blunt',    'Damage',   'Attack Bonus',        'Liquefaction/Impaction','Plantoids',28 },
    { 40, 'Mysterious Light',  'Mag',  'Wind',     'Damage',   'Max MP Boost',        'Wind dmg (Weight)',    'Arcana',   73 },
    { 40, 'Terror Touch',      'Phys', 'H2H',      'Damage',   'Defense Bonus',       'Compression/Reverb.',  'Undead',   28,  true },
    { 40, 'Battery Charge',  'Mag', 'Light',   'Buff',    'None',               'MP recovery',         'Arcana',       25,  true },
    { 42, 'Auroral Drape',     'Mag',  'Wind',     'Enfeeble', 'Fast Cast',           'None',                 'Empty',    71,  true },
    { 42, 'MP Drainkiss',      'Mag',  'Dark',     'Drain',    'None',                'MP drain',             'Amorphs',  20 },
    { 42, 'Venom Shell',       'Mag',  'Water',    'Enfeeble', 'Clear Mind',          'AoE Poison',           'Aquans',   86 },
    { 44, 'Blitzstrahl',       'Mag',  'Thunder',  'Damage',   'Magic Accuracy Bonus','Thunder dmg (Stun)',   'Arcana',   70,  true },
    { 44, 'Mandibular Bite',   'Phys', 'Slashing', 'Damage',   'Plantoid Killer',     'Induration',           'Vermin',   34 },
    { 44, 'Stinking Gas',      'Mag',  'Wind',     'Enfeeble', 'Auto Refresh',        'VIT down',             'Undead',   37 },
    { 46, 'Awful Eye',         'Mag',  'Water',    'Enfeeble', 'Clear Mind',          'STR down',             'Lizards',  32 },
    { 46, 'Geist Wall',        'Mag',  'Dark',     'Dispel',   'Auto Refresh',        'AoE Dispel',           'Lizards',  35,  true },
    { 46, 'Magnetite Cloud',   'Mag',  'Earth',    'Damage',   'Magic Defense Bonus', 'Breath (Earth/Weight)','Beastmen', 86 },
    { 48, 'Blood Saber',       'Mag',  'Dark',     'Drain',    'Auto Refresh',        'AoE HP drain',         'Undead',   48,  true },
    { 48, 'Jettatura',         'Mag',  'Dark',     'Enfeeble', 'None',                'Terror',               'Birds',    37 },
    { 48, 'Refueling',         'Mag',  'Wind',     'Buff',     'Resist Slow',         'Haste +15%',           'Arcana',   29,  true },
    { 48, 'Sickle Slash',      'Phys', 'H2H',      'Damage',   'Store TP',            'Compression',          'Vermin',   37 },
    { 50, 'Frightful Roar',    'Mag',  'Wind',     'Enfeeble', 'Auto Refresh',        'Defense down',         'Demons',   32 },
    { 50, 'Ice Break',         'Mag',  'Ice',      'Damage',   'Magic Defense Bonus', 'Ice dmg (Bind)',       'Arcana',   98,  true },
    { 50, 'Self-Destruct',     'Mag',  'Fire',     'Damage',   'Auto Refresh',        'Fire dmg (self KO)',   'Arcana',   100 },
    { 50, 'Medusa Javelin',  'Phys', 'Piercing', 'Enfeeble', '?',              'Petrify (SC ?)',      'Luminians',       71,  true },
    { 50, 'Goblin Rush',     'Phys', 'Blunt',  'Damage',  'None',               'Fusion/Impaction; can\'t be set','Beastmen',       50,  true },
    { 52, 'Cold Wave',         'Mag',  'Ice',      'Damage',   'Auto Refresh',        'Ice dmg (AGI down)',   'Arcana',   37 },
    { 52, 'Filamented Hold',   'Mag',  'Earth',    'Enfeeble', 'Clear Mind',          'AoE Slow',             'Vermin',   38 },
    { 54, 'Quadratic Continuum','Phys', 'Piercing', 'Damage',   'Defense Bonus',       'Unconfirmed',          'Empty',    50,  true },
    { 54, 'Hecatomb Wave',     'Mag',  'Wind',     'Damage',   'Max MP Boost',        'Breath (Wind)',        'Demons',   116 },
    { 54, 'Radiant Breath',    'Mag',  'Light',    'Damage',   'None',                'Breath (Light)',       'Dragons',  116 },
    { 56, 'Winds of Promyvion','Mag',  'Light',    'Enfeeble', 'Auto Refresh',        'None',                 'Empty',    108,  true },
    { 56, 'Feather Barrier',   'Mag',  'Wind',     'Buff',     'Resist Gravity',      'Evasion +20',          'Birds',    56,  true },
    { 58, 'Flying Hip Press',  'Mag',  'Wind',     'Damage',   'Max HP Boost',        'Breath (Wind)',        'Beastmen', 125 },
    { 58, 'Light of Penance',  'Mag',  'Light',    'Enfeeble', 'Auto Refresh',        'TP down / Blind',      'Beastmen', 38,  true },
    { 58, 'Magic Fruit',       'Mag',  'Light',    'Heal',     'Resist Sleep',        'Restores HP',          'Beasts',   72 },
    { 58, 'Kibosh',          'Mag', 'Thunder', 'Enfeeble','?',                  'Amnesia',             'Beastmen',91,  true },
    { 60, 'Death Scissors',    'Phys', 'Slashing', 'Damage',   'Attack Bonus',        'Compression/Reverb.',  'Vermin',   51 },
    { 60, 'Dimensional Death', 'Phys', 'H2H',      'Damage',   'Accuracy Bonus',      'Transfixion/Impaction','Undead',   48 },
    { 61, 'Maelstrom',         'Mag',  'Water',    'Damage',   'Clear Mind',          'Water dmg (STR down)', 'Aquans',   115,  true },
    { 61, 'Eyes On Me',        'Mag',  'Dark',     'Damage',   'Magic Attack Bonus',  'Dark dmg',             'Demons',   112 },
    { 61, 'Bad Breath',        'Mag',  'Earth',    'Enfeeble', 'Fast Cast',           'Breath (multi-ail.)',  'Plantoids',212,  true },
    { 62, '1000 Needles',      'Mag',  'Light',    'Damage',   'Beast Killer',        'Light dmg (fixed)',    'Plantoids',350 },
    { 62, 'Body Slam',         'Phys', 'Blunt',    'Damage',   'Max HP Boost',        'Impaction',            'Dragons',  74 },
    { 62, 'Memento Mori',      'Mag',  'Ice',      'Buff',     'Magic Attack Bonus',  'Magic Atk +20',        'Undead',   46 },
    { 63, 'Frenetic Rip',      'Phys', 'Blunt',    'Damage',   'Accuracy Bonus',      'Induration',           'Demons',   61 },
    { 63, 'Frypan',            'Phys', 'Blunt',    'Damage',   'Max HP Boost',        'Impaction (Stun)',     'Beastmen', 65 },
    { 63, 'Hydro Shot',        'Phys', 'H2H',      'Damage',   'Rapid Shot',          'Reverb./Fragmentation','Beastmen', 55 },
    { 63, 'Spinal Cleave',     'Phys', 'Slashing', 'Damage',   'Attack Bonus',        'Scission/Detonation',  'Undead',   61 },
    { 64, 'Feather Tickle',    'Mag',  'Wind',     'Enfeeble', 'Clear Mind',          'TP down',              'Birds',    48 },
    { 64, 'Voracious Trunk',   'Mag',  'Wind',     'Dispel',   'Auto Refresh',        'Steal buff',           'Beasts',   72 },
    { 64, 'Yawn',              'Mag',  'Light',    'Enfeeble', 'Resist Sleep',        'AoE Sleep',            'Birds',    55 },
    { 65, 'Infrasonics',       'Mag',  'Ice',      'Enfeeble', 'Magic Accuracy Bonus','Evasion down',         'Lizards',  42,  true },
    { 65, 'Zephyr Mantle',     'Mag',  'Wind',     'Buff',     'Conserve MP',         'Blink (4 shadows)',    'Dragons',  31 },
    { 66, 'Frost Breath',      'Mag',  'Ice',      'Damage',   'Conserve MP',         'Breath (Ice/Para.)',   'Lizards',  136,  true },
    { 66, 'Sandspray',         'Mag',  'Dark',     'Enfeeble', 'Clear Mind',          'AoE Blind',            'Beastmen', 43 },
    { 67, 'Diamondhide',       'Mag',  'Earth',    'Buff',     'None',                'AoE Stoneskin',        'Beastmen', 99 },
    { 67, 'Enervation',        'Mag',  'Dark',     'Enfeeble', 'Counter',             'Def / M.Def down',     'Beastmen', 48 },
    { 68, 'Warm-Up',           'Mag',  'Earth',    'Buff',     'Clear Mind',          'Acc/Eva +10',          'Beastmen', 59 },
    { 68, 'Firespit',          'Mag',  'Fire',     'Damage',   'Conserve MP',         'Fire dmg',             'Beastmen', 121 },
    { 69, 'Hysteric Barrage',  'Phys', 'H2H',      'Damage',   'Evasion Bonus',       'Detonation',           'Beastmen', 61 },
    { 69, 'Tail Slap',         'Phys', 'H2H',      'Damage',   'Store TP',            'Reverb./Fragmentation','Beastmen', 77 },
    { 69, 'Quake Stomp',     'Mag', 'Earth',   'Buff',    '?',                  'Next attack x2',      'Beastmen',38,  true },
    { 70, 'Amplification',     'Mag',  'Water',    'Buff',     'None',                'M.Atk/M.Def +10',      'Amorphs',  48 },
    { 70, 'Cannonball',        'Phys', 'H2H',      'Damage',   'None',                'Fusion',               'Vermin',   66 },
    { 71, 'Heat Breath',       'Mag',  'Fire',     'Damage',   'Magic Attack Bonus',  'Breath (Fire)',        'Beasts',   169 },
    { 71, 'Lowing',            'Mag',  'Fire',     'Enfeeble', 'Clear Mind',          'None',                 'Beasts',   66 },
    { 72, 'Disseverment',      'Phys', 'Piercing', 'Damage',   'Accuracy Bonus',      'Distortion',           'Luminians',74 },
    { 72, 'Saline Coat',       'Mag',  'Light',    'Buff',     'Defense Bonus',       'Magic dmg taken down', 'Luminians',66 },
    { 72, 'Sinker Drill',    'Phys','?',       'Damage',  '?',                  'Gravitation/Reverb.; can\'t be set','Arcana',  91,  true },
    { 73, 'Mind Blast',        'Mag',  'Thunder',  'Damage',   'Clear Mind',          'Thunder dmg (Para.)',  'Demons',   82 },
    { 73, 'Ram Charge',        'Phys', 'Blunt',    'Damage',   'Lizard Killer',       'Fragmentation',        'Beasts',   79 },
    { 73, 'Temporal Shift',    'Mag',  'Thunder',  'Damage',   'Attack Bonus',        'Thunder dmg (Stun)',   'Luminians',48 },
    { 74, 'Actinic Burst',     'Mag',  'Light',    'Enfeeble', 'Auto Refresh',        'AoE Flash',            'Luminians',24 },
    { 74, 'Magic Hammer',      'Mag',  'Light',    'Damage',   'None',                'Light dmg (MP drain)', 'Beastmen', 30,  true },
    { 74, 'Reactor Cool',      'Mag',  'Ice',      'Enfeeble', 'Magic Defense Bonus', 'None',                 'Luminians',28,  true },
    { 75, 'Exuviation',        'Mag',  'Fire',     'Heal',     'Resist Sleep',        'Cure + remove ail.',   'Vermin',   40 },
    { 75, 'Plasma Charge',     'Mag',  'Thunder',  'Damage',   'Auto Refresh',        'Thunder dmg',          'Luminians',24 },
    { 75, 'Vertical Cleave',   'Phys', 'Slashing', 'Damage',   'Defense Bonus',       'Gravitation',          'Luminians',86 },
    { 75, 'Rail Cannon',     'Mag', 'Light',   'Damage',  '?',                  'Light dmg; can\'t be set','—',       126,  true },
}

-- Normalize into keyed records the module can index by a stable key.
-- key = lowercase name with non-alphanumerics stripped.
local function keyify(name)
    return (name:lower():gsub('[^%w]', ''))
end

M.SPELLS = {}       -- array of { key, lvl, name, kind, elem, role, trait, prop, fam, mp, hz, aliases, stats }
M.BY_KEY = {}       -- key -> record
M.BY_NAME = {}      -- exact name -> record

-- In-game spell-name variants as they appear in the "<player> learns X." chat
-- message. A few HorizonXI spells are shown/announced under a shortened name
-- (the client truncates long names), so learn-detection must match those too.
-- key -> array of in-game name strings. The tracker's display still uses the
-- full name from M.LIST above; these are only for matching the learn message.
M.ALIASES = {
    quadraticcontinuum = { 'Quad. Continuum' },
    windsofpromyvion   = { 'Winds of Promy.' },
}

-- Stats a spell adds or takes away while it's set, as printed on its in-game
-- card (cards/ folder). key -> text. Spells whose card lists none aren't here.
M.STATS = {
    ['1000needles']    = 'VIT+3 AGI+3',
    actinicburst       = 'HP+20 CHR+2',
    amplification      = 'HP-5 MP+5',
    auroraldrape       = 'INT+1',
    awfuleye           = 'MND+1',
    batterycharge      = 'MP+10 MND+1',
    badbreath          = 'INT+2 MND+2',
    battledance        = 'DEX+2',
    blastbomb          = 'STR+1',
    blitzstrahl        = 'DEX+3',
    blooddrain         = 'HP-5 MP+5',
    bloodsaber         = 'HP-5 MP+5',
    bludgeon           = 'STR+1',
    bodyslam           = 'VIT+1 MP+5',
    bombtoss           = 'STR+2',
    cannonball         = 'STR+1 DEX+1',
    chaoticeye         = 'AGI+1',
    clawcyclone        = 'VIT+1',
    coldwave           = 'INT-1',
    cursedsphere       = 'MND+1',
    deathray           = 'HP-5 MP+5',
    deathscissors      = 'MND+2 CHR+2 HP+5',
    diamondhide        = 'VIT+1',
    digest             = 'HP-5 MP+5',
    dimensionaldeath   = 'DEX+1 CHR+1 HP+5',
    disseverment       = 'INT+1 MND-1',
    emptythrash        = 'STR+1',
    enervation         = 'HP-5 MP+5',
    exuviation         = 'HP+5 MP+5 CHR+1',
    eyesonme           = 'HP-5 MP+15',
    featherstorm       = 'CHR+2 HP+5',
    feathertickle      = 'AGI+1',
    filamentedhold     = 'VIT+1',
    firespit           = 'STR+3',
    flyinghippress     = 'AGI+1',
    footkick           = 'AGI+1',
    freneticrip        = 'INT+1',
    frightfulroar      = 'AGI+2',
    frostbreath        = 'INT-2',
    frypan             = 'DEX+2',
    geistwall          = 'HP-5 MP+10',
    grandslam          = 'INT+1',
    headbutt           = 'DEX+2',
    healingbreeze      = 'CHR+2 HP+10',
    heatbreath         = 'STR+3',
    hecatombwave       = 'AGI+1',
    helldive           = 'CHR+1 HP+5',
    hydroshot          = 'MND+2',
    hystericbarrage    = 'DEX+2 AGI+1',
    icebreak           = 'INT+1',
    infrasonics        = 'INT+1',
    jetstream          = 'DEX+2',
    jettatura          = 'MP+15',
    lightofpenance     = 'CHR+1 HP+15',
    lowing             = 'HP-5',
    maelstrom          = 'MND+2',
    magicfruit         = 'CHR+1 HP+5',
    magichammer        = 'MP-5 MND+2',
    magnetitecloud     = 'VIT+2',
    mandibularbite     = 'INT+1',
    mementomori        = 'INT+1',
    mindblast          = 'MP+5 MND+1',
    mpdrainkiss        = 'MP+5',
    mysteriouslight    = 'AGI+3',
    pineconebomb       = 'STR+1',
    plasmacharge       = 'STR+3 DEX+3',
    poisonbreath       = 'MND+1',
    pollen             = 'CHR+1 HP+5',
    powerattack        = 'MND+1',
    quadraticcontinuum = 'DEX+2 CHR-1',
    queasyshroom       = 'HP-5 MP+5',
    radiantbreath      = 'CHR+1 HP+5',
    ramcharge          = 'HP+5',
    reactorcool        = 'INT+3 MND+3',
    refueling          = 'AGI+2',
    salinecoat         = 'MP+10 VIT+2 AGI+2',
    sandspin           = 'VIT+1',
    sandspray          = 'VIT+1',
    screwdriver        = 'VIT+1 CHR+1 HP+10',
    selfdestruct       = 'STR+2',
    sheepsong          = 'CHR+1 HP+5',
    sickleslash        = 'HP-5 MP+15',
    smiteofrage        = 'AGI+3',
    soporific          = 'HP-5 MP+5',
    spinalcleave       = 'VIT+2 INT+1 MND+1',
    sproutsmack        = 'MND+1',
    stinkinggas        = 'AGI+1',
    tailslap           = 'MND+2',
    temporalshift      = 'HP+10 MP+15',
    terrortouch        = 'HP-5 MP+10',
    uppercut           = 'STR+2 DEX+1',
    vanitydive         = 'AGI+1',
    venomshell         = 'MND+2',
    verticalcleave     = 'VIT+1 HP-5 MP+5',
    voracioustrunk     = 'AGI+2',
    warmup             = 'VIT+1',
    wildcarrot         = 'HP+5',
    wildoats           = 'CHR+1 HP+10',
    windsofpromyvion   = 'MND+1 CHR-2',
    yawn               = 'CHR+1 HP+5',
    zephyrmantle       = 'AGI+2',
}

for _, r in ipairs(M.LIST) do
    local rec = {
        lvl   = r[1],
        name  = r[2],
        kind  = r[3],
        elem  = r[4],
        role  = r[5],
        trait = r[6],
        prop  = r[7],
        fam   = r[8],
        mp    = r[9],
        hz    = r[10] or false,
        key   = keyify(r[2]),
    }
    rec.aliases = M.ALIASES[rec.key]
    rec.stats   = M.STATS[rec.key]
    M.SPELLS[#M.SPELLS + 1] = rec
    M.BY_KEY[rec.key]  = rec
    M.BY_NAME[rec.name] = rec
end

M.COUNT = #M.SPELLS
M.keyify = keyify

-- Distinct value lists for filters (kept in a friendly order).
M.TRAITS = {}
do
    local seen = {}
    for _, r in ipairs(M.SPELLS) do
        if r.trait and r.trait ~= 'None' and r.trait ~= '?' and not seen[r.trait] then
            seen[r.trait] = true
            M.TRAITS[#M.TRAITS + 1] = r.trait
        end
    end
    table.sort(M.TRAITS)
end

M.FAMILIES = { 'Beasts', 'Beastmen', 'Plantoids', 'Vermin', 'Aquans', 'Birds',
               'Lizards', 'Amorphs', 'Arcana', 'Undead', 'Demons', 'Dragons', 'Luminians', 'Empty' }

M.ROLES = { 'Damage', 'Heal', 'Buff', 'Enfeeble', 'Drain', 'Dispel' }

return M
