#!/bin/sh
# Adds the wedding invitation's game totals into the shared scoreboard (this site's
# data/scores.json), then empties the wedding site's own file so they are counted once.
# A backup of both files is kept next to them. Running it again adds nothing new.
#
#   sh /var/www/jd-invitation/deploy/merge-scores.sh
set -e

SHARED=/var/www/jd-invitation/data/scores.json
WEDDING=/docker/jithin-dona-wedding/data/scores.json
STAMP=$(date +%Y%m%d-%H%M%S)

[ -f "$WEDDING" ] || { echo "No wedding scores to add."; exit 0; }
cp "$SHARED" "$SHARED.bak-$STAMP"
cp "$WEDDING" "$WEDDING.bak-$STAMP"

# stop both games' servers while the files change, so no round is lost or counted twice;
# they are started again however the script ends
restart() {
  docker start jd-bigday-invitation >/dev/null
  (cd /docker/jithin-dona-wedding && docker compose -p jithin-dona-wedding start >/dev/null)
}
trap restart EXIT
docker stop jd-bigday-invitation >/dev/null
(cd /docker/jithin-dona-wedding && docker compose -p jithin-dona-wedding stop >/dev/null)

docker run --rm -v /var/www:/var/www -v /docker:/docker node:22-alpine node -e '
const fs = require("fs");
const [shared, wedding] = process.argv.slice(1);
const read = (f) => { try { return JSON.parse(fs.readFileSync(f, "utf8")) || {}; } catch (e) { return {}; } };
const a = read(shared), b = read(wedding);
const keys = ["groom", "bride", "groomPlayers", "bridePlayers"];
const sum = {};
for (const k of keys) sum[k] = (Number(a[k]) || 0) + (Number(b[k]) || 0);
fs.writeFileSync(shared, JSON.stringify(sum));
fs.writeFileSync(wedding, JSON.stringify({ groom: 0, bride: 0, groomPlayers: 0, bridePlayers: 0 }));
console.log("bigday  ", JSON.stringify(a));
console.log("wedding ", JSON.stringify(b));
console.log("shared  ", JSON.stringify(sum));
' "$SHARED" "$WEDDING"

echo "Done. Both games now share one scoreboard."
