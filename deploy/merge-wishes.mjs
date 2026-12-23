/**
 * One wall for all three invitations: copies the wishes from the engagement and
 * wedding invitations into this server's wishes.json (the shared wall).
 *
 * Safe to run more than once: a wish already on the wall is not added again.
 * A backup of every file it reads is written next to it first (wishes.json.bak-<time>).
 * Stop this site's container before running it and start it again afterwards
 * (deploy/merge-wishes.sh does all of that).
 *
 *   node merge-wishes.mjs <shared wishes.json> <other wishes.json> [<other wishes.json> ...]
 */
import fs from 'node:fs';

const [target, ...sources] = process.argv.slice(2);
if (!target || !sources.length) {
  console.error('usage: node merge-wishes.mjs <shared wishes.json> <other wishes.json> ...');
  process.exit(1);
}

const KEEP = 10000;
const stamp = new Date().toISOString().replace(/[:.]/g, '-');

function read(file) {
  if (!fs.existsSync(file)) { console.log(`  (not found, skipped) ${file}`); return []; }
  fs.copyFileSync(file, `${file}.bak-${stamp}`);
  const data = JSON.parse(fs.readFileSync(file, 'utf8'));
  if (!Array.isArray(data)) throw new Error(`${file} is not a list of wishes`);
  return data;
}

const clean = (w) => w && typeof w.message === 'string' && w.message.trim()
  ? { name: String(w.name || 'A well-wisher').trim().slice(0, 60) || 'A well-wisher', message: w.message.trim().slice(0, 500), at: Number(w.at) || 0 }
  : null;
const key = (w) => `${w.name.toLowerCase()}|${w.message.toLowerCase().replace(/\s+/g, ' ')}`;

const all = [];
for (const file of [target, ...sources]) {
  const list = read(file).map(clean).filter(Boolean);
  console.log(`  ${String(list.length).padStart(5)} wishes in ${file}`);
  all.push(...list);
}

// the same wish (same name and words) posted on two sites, or copied before, counts once
const seen = new Map();
for (const w of all) {
  const k = key(w);
  const had = seen.get(k);
  if (!had || (w.at && w.at < had.at)) seen.set(k, w);
}

let merged = [...seen.values()].sort((a, b) => b.at - a.at);
// no two wishes with the same time (the wall's "newer than" check relies on it)
for (let i = merged.length - 2; i >= 0; i--) {
  if (merged[i].at <= merged[i + 1].at) merged[i].at = merged[i + 1].at + 1;
}
merged = merged.slice(0, KEEP);

const tmp = `${target}.tmp`;
fs.writeFileSync(tmp, JSON.stringify(merged));
fs.renameSync(tmp, target);
console.log(`  ${String(merged.length).padStart(5)} wishes now on the shared wall (${all.length - merged.length} duplicates left out)`);
