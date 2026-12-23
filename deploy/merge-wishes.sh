#!/bin/sh
# Copies the wishes of the engagement and wedding invitations into the shared wall
# (this site's data/wishes.json). Safe to run again; backups are kept next to each file.
#
#   sh /var/www/jd-invitation/deploy/merge-wishes.sh
set -e

APP_DIR=/var/www/jd-invitation
SHARED=$APP_DIR/data/wishes.json
WEDDING=/docker/jithin-dona-wedding/data/wishes.json
ENGAGEMENT=/var/www/invitation/data/wishes.json

[ -f "$SHARED" ] || echo '[]' > "$SHARED"

# stop the shared wall while its file is rewritten, so no new wish is overwritten
docker stop jd-bigday-invitation >/dev/null
docker run --rm \
  -v /var/www:/var/www -v /docker:/docker \
  node:22-alpine node "$APP_DIR/deploy/merge-wishes.mjs" "$SHARED" "$WEDDING" "$ENGAGEMENT" \
  || { docker start jd-bigday-invitation >/dev/null; exit 1; }
docker start jd-bigday-invitation >/dev/null
echo "Done. The shared wall is running again."
