#!/bin/sh
set -e
umask 027
printf '%s\n' "$DB_CONNINFO" > /tmp/db.conninfo
chown root:app /tmp/db.conninfo
umask 022
setpriv --reuid=app --regid=app --clear-groups fcgiwrap -f -c 4 -s unix:/tmp/fcgi.sock &
exec nginx -g 'daemon off;'
