#!/bin/sh
# Runs the invitation as a Docker container behind the VPS's Traefik (HTTPS via Let's Encrypt).
# Uses the files in /var/www/jd-invitation; wishes and scores stay in /var/www/jd-invitation/data.
#
#   sh /var/www/jd-invitation/deploy/docker-run.sh
#
# Safe to run again after uploading new files: it replaces the old container.
set -e

NAME=jd-bigday-invitation
DOMAIN=jithin-dona-bigday-invitation.upgrowa.com
APP_DIR=/var/www/jd-invitation

# Join the same Docker network as the existing invitation container, so Traefik can reach it
NETWORK=$(docker inspect dona-jithin-invitation -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' 2>/dev/null | awk '{print $1}')
NETWORK=${NETWORK:-traefik-stsd_default}
echo "Using Docker network: $NETWORK"

mkdir -p "$APP_DIR/data"
docker rm -f "$NAME" >/dev/null 2>&1 || true

docker run -d \
  --name "$NAME" \
  --restart unless-stopped \
  --network "$NETWORK" \
  -v "$APP_DIR:/app" \
  -w /app \
  -e NODE_ENV=production \
  -e PORT=8080 \
  -e HOST=0.0.0.0 \
  -l traefik.enable=true \
  -l traefik.http.routers.jdbigday.entrypoints=websecure \
  -l "traefik.http.routers.jdbigday.rule=Host(\`$DOMAIN\`)" \
  -l traefik.http.routers.jdbigday.tls.certresolver=letsencrypt \
  -l traefik.http.services.jdbigday.loadbalancer.server.port=8080 \
  node:22-alpine node server.js

sleep 2
docker logs --tail 5 "$NAME"
echo "Done. Open https://$DOMAIN"
