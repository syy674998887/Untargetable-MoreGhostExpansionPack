import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const modRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const gameRoot = resolve(modRoot, '../..');
const read = (file) => readFile(file, 'utf8');
const resourcePath = (file) => resolve(gameRoot, file.replace(/^res:\/\//, ''));

function field(text, name) {
  const body = text.split('[resource]')[1];
  assert.ok(body, 'Missing [resource] section');
  const match = body.match(new RegExp(`^${name} = (.*)$`, 'm'));
  assert.ok(match, `Missing field: ${name}`);
  return match[1].trim();
}

function references(text) {
  return new Map([...text.matchAll(/\[ext_resource path="([^"]+)"[^\r\n]* id=(\d+)\]/g)]
    .map((match) => [match[2], resourcePath(match[1])]));
}

function resourceArray(text, name) {
  const paths = references(text);
  return [...field(text, name).matchAll(/ExtResource\(\s*(\d+)\s*\)/g)].map((match) => {
    assert.ok(paths.has(match[1]), `Unknown resource reference: ${match[1]}`);
    return paths.get(match[1]);
  });
}

const content = await read(resolve(modRoot, 'NewContentData.tres'));
const dictionary = field(content, 'extra_starting_weapons');
assert.equal(dictionary, '{');
const dictionaryBody = content.match(/^extra_starting_weapons = \{\r?\n([\s\S]*?)^\}/m)?.[1];
assert.ok(dictionaryBody, 'Missing extra_starting_weapons dictionary');
const options = new Map();
for (const line of dictionaryBody.trim().split(/\r?\n/)) {
  const match = line.match(/^"(character_[^"]+)": (\[[^\r\n]*\]),?$/);
  assert.ok(match, `Invalid configuration row: ${line}`);
  assert.ok(!options.has(match[1]), `Duplicate character: ${match[1]}`);
  const weapons = JSON.parse(match[2]);
  assert.ok(weapons.every((weapon) => typeof weapon === 'string'));
  assert.equal(new Set(weapons).size, weapons.length, `Duplicate option: ${match[1]}`);
  options.set(match[1], weapons);
}

const characters = new Map();
const sets = [
  ['base_game_set.tres', 50],
  ['dlc1_abyssal_terrors_set.tres', 14],
  ['dlc2_primal_dread_set.tres', 10],
];
for (const [file, expected] of sets) {
  const paths = resourceArray(await read(resolve(gameRoot, 'updates/item_sets', file)), 'characters');
  assert.equal(paths.length, expected, `Character count: ${file}`);
  for (const filePath of paths) {
    const text = await read(filePath);
    const characterId = JSON.parse(field(text, 'my_id'));
    assert.ok(!characters.has(characterId), `Duplicate official character: ${characterId}`);
    characters.set(characterId, text);
  }
}
assert.deepEqual([...options.keys()].sort(), [...characters.keys()].sort(), 'Official character coverage');

const registered = new Map();
for (const file of resourceArray(content, 'weapons')) {
  const text = await read(file);
  const weaponId = JSON.parse(field(text, 'my_id'));
  assert.ok(!registered.has(weaponId), `Duplicate registered ID: ${weaponId}`);
  const match = weaponId.match(/^weapon_mgep_ghost_(.+)_([1-4])$/);
  assert.ok(match, `Unexpected weapon ID: ${weaponId}`);
  assert.equal(Number(field(text, 'tier')), Number(match[2]) - 1, weaponId);
  assert.equal(field(text, 'unlocked_by_default'), 'true', weaponId);
  registered.set(weaponId, { text, family: match[1], tier: Number(match[2]) - 1 });
}
assert.equal(registered.size, 44);

const names = {
  pruner: '幽魂修枝剪', sword: '幽魂剑', trident: '幽魂三叉戟', wrench: '幽魂扳手',
  spiky_shield: '幽魂尖刺盾', jousting_lance: '幽魂骑枪', bow: '幽魂弓',
  pistol: '幽魂手枪', rocket_launcher: '幽魂火箭筒', taser: '幽魂电击枪', wand: '幽魂魔杖',
};
const rationale = await read(resolve(modRoot, 'docs/STARTING_WEAPONS.zh-CN.md'));
const rows = new Map();
for (const match of rationale.matchAll(/^\| `([^`]+)`[^|]*\| ([^|]+)\| ([^\r\n]+)\|\s*$/gm)) {
  const characterId = `character_${match[1]}`;
  assert.ok(!rows.has(characterId), `Duplicate rationale: ${characterId}`);
  rows.set(characterId, match[2].trim());
  assert.ok(match[3].trim().length > 0, `Missing rationale: ${characterId}`);
}
assert.deepEqual([...rows.keys()].sort(), [...characters.keys()].sort(), 'Rationale character coverage');

const tierTwo = new Set(['character_king', 'character_knight', 'character_dwarf', 'character_sailor']);
let optionCount = 0;
let nonemptyCount = 0;
for (const [characterId, text] of characters) {
  const weapons = options.get(characterId);
  const effects = await Promise.all(resourceArray(text, 'effects').map(read));
  const restrictions = new Map(effects.map((effect) => [JSON.parse(field(effect, 'key')), Number(field(effect, 'value'))]));
  const noWeapons = effects.some((effect) => field(effect, 'text_key') === '"effect_no_weapons"');
  assert.equal(weapons.length === 0, noWeapons, `No-weapons restriction: ${characterId}`);
  if (characterId === 'character_one_arm') assert.equal(weapons.length, 1);
  if (weapons.length) nonemptyCount += 1;
  optionCount += weapons.length;
  const labels = [];
  for (const weaponId of weapons) {
    assert.ok(registered.has(weaponId), `Unregistered option: ${weaponId}`);
    const weapon = registered.get(weaponId);
    assert.equal(weapon.tier, tierTwo.has(characterId) ? 1 : 0, `Starting tier: ${characterId}`);
    if (restrictions.has('min_weapon_tier')) assert.ok(weapon.tier >= restrictions.get('min_weapon_tier'), characterId);
    if (restrictions.has('max_weapon_tier')) assert.ok(weapon.tier <= restrictions.get('max_weapon_tier'), characterId);
    const weaponType = Number(field(weapon.text, 'type'));
    if (restrictions.get('no_melee_weapons')) assert.notEqual(weaponType, 0, characterId);
    if (restrictions.get('no_ranged_weapons')) assert.notEqual(weaponType, 1, characterId);
    if (effects.some((effect) => field(effect, 'text_key') === '"effect_no_structures"')) {
      assert.ok(!['wrench', 'pruner'].includes(weapon.family), `Forbidden structure: ${characterId}`);
    }
    assert.ok(names[weapon.family], `Unknown weapon family: ${weapon.family}`);
    labels.push(`${names[weapon.family]} ${weapon.tier === 1 ? 'II' : 'I'}`);
  }
  assert.equal(rows.get(characterId), labels.length ? labels.join('、') : '空数组', `Documented options: ${characterId}`);
}
assert.equal(nonemptyCount, 72);
assert.equal(optionCount, 104);
console.log(`PASS: ${characters.size} characters (50/14/10), ${nonemptyCount} with options, ${optionCount} options, ${registered.size} registered weapons; IDs, tiers, restrictions and all rationale rows match.`);
