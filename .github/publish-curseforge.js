// Uploads one GitHub release zip of this repository to its CurseForge project. Run by the workflow only.
// The token comes from the environment and is never printed.
'use strict';
const fs = require('fs');
const PROJECT = '1840690';
const RETAIL = 517; // CurseForge's game-version type for World of Warcraft Retail
const patchOf = (n) => `${Math.floor(n / 10000)}.${Math.floor((n % 10000) / 100)}.${n % 100}`;

async function main() {
  const [zip, version, notesFile] = process.argv.slice(2);
  const token = process.env.CF_API_KEY;
  if (!token) throw new Error('CF_API_KEY is not set');
  const release = JSON.parse(fs.readFileSync('release.json', 'utf8')).releases[0];
  if (release.version !== version || release.filename !== zip) throw new Error(`release.json is for ${release.version} / ${release.filename}`);
  const wanted = release.metadata.filter((m) => m.flavor === 'mainline').map((m) => patchOf(m.interface));
  const res = await fetch('https://wow.curseforge.com/api/game/wow/versions', { headers: { 'X-Api-Token': token } });
  if (!res.ok) throw new Error('CurseForge game versions: HTTP ' + res.status);
  const versions = await res.json();
  const ids = [];
  for (const patch of wanted) {
    const hit = versions.find((v) => v.gameVersionTypeID === RETAIL && v.name === patch);
    if (hit) ids.push(hit.id); else console.log('CurseForge lists no Retail ' + patch + ': left out');
  }
  if (!ids.length) throw new Error('CurseForge lists none of ' + wanted.join(', ') + '. Nothing was uploaded.');
  const metadata = { changelog: fs.readFileSync(notesFile, 'utf8'), changelogType: 'markdown', displayName: 'BANZAI UI - EllesmereUI ' + version, gameVersions: ids, releaseType: 'release' };
  const form = new FormData();
  form.append('metadata', JSON.stringify(metadata));
  form.append('file', new Blob([fs.readFileSync(zip)], { type: 'application/zip' }), zip);
  const up = await fetch(`https://wow.curseforge.com/api/projects/${PROJECT}/upload-file`, { method: 'POST', headers: { 'X-Api-Token': token }, body: form });
  const text = await up.text();
  if (!up.ok) throw new Error('CurseForge upload: HTTP ' + up.status + ' ' + text.slice(0, 300));
  console.log('uploaded to CurseForge project ' + PROJECT + ': ' + text);
}
main().catch((e) => { console.error(e.message); process.exit(1); });
