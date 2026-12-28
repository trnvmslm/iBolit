#!/bin/sh
set -eu
mkdir -p /backups
file="/backups/ibolit_$(date +%Y-%m-%d_%H-%M-%S).dump"
pg_dump --format=custom --file="$file.part"
mv "$file.part" "$file"
ls -1t /backups/ibolit_*.dump | tail -n +8 | xargs -r rm -f
echo "Backup saved: $file"
