#!/usr/bin/env node
// Demon-2048 의 몬스터·타입·기술·특성 데이터를 data/*.json 으로 옮기고, (--art 를 주면) 그림을 assets/ 로 복사해요.
// 쓰는 법 (2048-rpg 폴더에서):
//   node tools/import_demon2048.js ../2048          데이터만 다시 만들기
//   node tools/import_demon2048.js ../2048 --art    데이터 + 그림 복사
// 첫 인자는 Demon-2048 저장소 폴더예요 (안에 www/js/monster.js 가 있어야 해요).
'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const args = process.argv.slice(2);
const src = path.resolve(args.find((a) => !a.startsWith('--')) || '../2048');
const withArt = args.includes('--art');
const root = path.resolve(__dirname, '..');
const js = (f) => fs.readFileSync(path.join(src, 'www/js', f), 'utf8');

if (!fs.existsSync(path.join(src, 'www/js/monster.js'))) {
  console.error(`Demon-2048 폴더를 못 찾았어요: ${src}\n예) node tools/import_demon2048.js C:\\My_Project_Pri\\2048`);
  process.exit(1);
}

// 'const NAME = ' 뒤의 { } 또는 [ ] 한 덩어리를 그대로 꺼내서 값으로 읽어요
function grab(code, name) {
  const m = new RegExp(`const ${name}\\s*=\\s*`).exec(code);
  if (!m) throw new Error(`${name} 을 못 찾았어요`);
  let i = m.index + m[0].length;
  const open = code[i], close = open === '[' ? ']' : '}';
  let depth = 0, q = null;
  for (let j = i; j < code.length; j++) {
    const c = code[j];
    if (q) { if (c === '\\') j++; else if (c === q) q = null; continue; }
    if (c === "'" || c === '"' || c === '`') { q = c; continue; }
    if (c === '/' && code[j + 1] === '/') { j = code.indexOf('\n', j); continue; }
    if (c === open) depth++;
    else if (c === close && --depth === 0) return vm.runInNewContext(`(${code.slice(i, j + 1)})`);
  }
  throw new Error(`${name} 의 끝을 못 찾았어요`);
}

const mon = js('monster.js'), arena = js('arena.js');
const GRADES = grab(mon, 'GRADES'), TRAITS = grab(mon, 'TRAITS'), MONS = grab(mon, 'MONS');
const TYPES = grab(arena, 'TYPES'), BEATS = grab(arena, 'BEATS'), MON_TYPE = grab(arena, 'MON_TYPE');
const SKILLS = grab(arena, 'SKILLS'), SIG = grab(arena, 'SIG'), RAGE_SK = grab(arena, 'RAGE_SK'), NEU = grab(arena, 'NEU');
const TR = grab(arena, 'TR'), DEF_TRAIT = grab(arena, 'DEF_TRAIT');

const monsters = MONS.map((m) => {
  const type = MON_TYPE[m.id] || m.t || 'cosmic';
  return {
    id: m.id, art: m.art || m.id, grade: m.g, type,
    trait: m.tr || DEF_TRAIT[type] || 'focus',
    names: m.names,
    sig: SIG[m.id] ? SIG[m.id].id : null
  };
});

const out = (f, v) => {
  const p = path.join(root, 'data', f);
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, JSON.stringify(v, null, "\t") + '\n');
  console.log(`data/${f}`);
};
const meta = { from: 'Demon-2048', made: 'tools/import_demon2048.js' };
out('monsters.json', { ...meta, grades: GRADES, monsters });
out('types.json', { ...meta, types: TYPES, beats: BEATS, strong: 1.5, weak: 0.75, note: 'cosmic 은 공격·방어 모두 1배' });
out('skills.json', {
  ...meta,
  stage2: [0, 1, 4, 5], stage3: [2, 3, 6, 7],
  by_type: SKILLS, signature: SIG, rage: RAGE_SK, neutral: NEU
});
out('traits.json', { ...meta, traits: TRAITS, values: TR, default_by_type: DEF_TRAIT });
console.log(`몬스터 ${monsters.length}마리`);

if (withArt) {
  const img = (p) => path.join(src, 'www/images', p);
  const copy = (from, to) => {
    if (!fs.existsSync(from)) { console.warn(`없음: ${from}`); return 0; }
    fs.mkdirSync(path.dirname(to), { recursive: true });
    fs.copyFileSync(from, to);
    return 1;
  };
  let n = 0;
  for (const m of monsters) for (const s of [1, 2, 3]) n += copy(img(`monsters/${m.art}-${s}.webp`), path.join(root, `assets/monsters/${m.art}-${s}.webp`));
  for (const g of ['n', 'a', 'r', 'h', 'l']) n += copy(img(`monsters/egg-${g}.webp`), path.join(root, `assets/monsters/egg-${g}.webp`));
  for (const t of Object.keys(TYPES)) n += copy(img(`arena/type-${t}.webp`), path.join(root, `assets/ui/types/${t}.webp`));
  for (const d of ['fx', 'rage']) {
    const dir = img(`arena/${d}`);
    if (fs.existsSync(dir)) for (const f of fs.readdirSync(dir)) n += copy(path.join(dir, f), path.join(root, `assets/battle/${d}/${f}`));
  }
  console.log(`그림 ${n}장 복사 (assets/monsters 는 저장소에 안 올라가요)`);
}
