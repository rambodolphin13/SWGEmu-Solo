#!/bin/bash
# Native SWG-035 connection reuse check on a throwaway socket-only MariaDB (no TCP, own datadir, removed after).
# Usage, as an ordinary WSL user:  bash run_native.sh SWGEMU_SQL LABEL=RESULTSET_DIR [LABEL=RESULTSET_DIR ...]
# Each RESULTSET_DIR holds one revision of server/db/ResultSet.h. Prints PASS/FAIL per case and revision.
set -u
here=$(dirname "$(realpath "$0")")
sql=$1; shift
T=$(mktemp -d /tmp/g2native.XXXXXX)
cleanup() {
  [ -f "$T/pid" ] && kill "$(cat "$T/pid")" 2>/dev/null && sleep 2
  rm -rf "$T"
}
trap cleanup EXIT
mariadb-install-db --no-defaults --datadir="$T/data" --auth-root-authentication-method=normal \
  --skip-test-db --user="$(whoami)" > "$T/install.log" 2>&1 || { tail "$T/install.log"; exit 2; }
/usr/sbin/mariadbd --no-defaults --datadir="$T/data" --socket="$T/sock" --skip-networking \
  --pid-file="$T/pid" --log-error="$T/err" &
for i in $(seq 60); do [ -S "$T/sock" ] && break; sleep 0.5; done
db() { mariadb --no-defaults -S "$T/sock" -u root "$@"; }
schema() {
  db -e "DROP DATABASE IF EXISTS swgemu; CREATE DATABASE swgemu"
  # The shipped definitions plus the archived db_deleted update the server code relies on.
  for t in characters characters_dirty deleted_characters; do
    sed 's/\r$//' "$sql" | awk -v t="$t" '$0 ~ "CREATE TABLE  `swgemu`.`" t "`" {p=1} p {print} p && /;$/ {exit}'
  done | db swgemu
  db swgemu -e 'ALTER TABLE deleted_characters ADD COLUMN db_deleted BOOLEAN NOT NULL DEFAULT 0 AFTER creation_date'
}
status=0
for pair in "$@"; do
  label=${pair%%=*}; dir=${pair#*=}
  g++ -std=c++17 -O1 -o "$T/reuse_$label" -I "$dir" -I "$here/stub" $(mariadb_config --cflags) \
    "$here/reuse_native.cpp" $(mariadb_config --libs) -lpthread || { echo "build $label failed"; status=2; continue; }
  schema
  echo "== $label ($(sha256sum "$dir/ResultSet.h" | cut -c1-12))"
  "$T/reuse_$label" "$T/sock"
  echo "exit $label $?"
done
exit $status
