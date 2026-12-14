// Read only a stopped sandbox copy. BerkeleyDB uses native uint64 scene object keys.
#include <db.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    DB *db;
    if (argc != 3 || db_create(&db, NULL, 0) ||
        db->open(db, NULL, "sceneobjects.db", NULL, DB_UNKNOWN, DB_RDONLY, 0))
        return 2;
    uint64_t oid = strtoull(argv[1], NULL, 10);
    DBT key = {0}, value = {0};
    key.data = &oid;
    key.size = sizeof oid;
    int rc = db->get(db, NULL, &key, &value, 0);
    printf("sceneobjects %s rc=%d bytes=%u\n", argv[1], rc, value.size);
    if (db->close(db, 0))
        return 2;
    if (atoi(argv[2]))
        return !(rc == 0 && value.size > 0);
    return rc != DB_NOTFOUND;
}
