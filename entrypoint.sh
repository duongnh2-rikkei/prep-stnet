#!/bin/sh
set -e
umask 027
printf '%s\n' "$DB_CONNINFO" > /tmp/db.conninfo
chown root:app /tmp/db.conninfo
umask 022
# a restart keeps /tmp, and fcgiwrap cannot bind over the old socket
rm -f /tmp/fcgi.sock
setpriv --reuid=app --regid=app --clear-groups fcgiwrap -f -c 4 -s unix:/tmp/fcgi.sock &
exec nginx -g 'daemon off;'
