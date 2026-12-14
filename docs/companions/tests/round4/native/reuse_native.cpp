// SWG-035 connection reuse, native. Compiles the real server/db/ResultSet.h (pass its folder first with -I)
// against libmariadb and a disposable socket-only MariaDB. executeQuery() below repeats
// MySqlDatabase::executeQuery (src/server/db/MySqlDatabase.cpp): lock, mysql_query, store, new ResultSet,
// unlock. Thread A runs the login handler's deletion SQL; thread B runs one statement on the same
// connection between A's INSERT and A's count read, as any other thread using the pool can.
// Exit 0 only if every case keeps its own counters and rows.
#include <mysql.h>
#include <condition_variable>
#include <cstdio>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include "ResultSet.h"

using server::db::mysql::ResultSet;

static MYSQL conn;
static std::mutex connectionLock; // MySqlDatabase's Locker(this)

static ResultSet* executeQuery(const std::string& statement) {
	std::lock_guard<std::mutex> locker(connectionLock);
	while (mysql_query(&conn, statement.c_str())) {
		if (mysql_errno(&conn) != 1205) {
			fprintf(stderr, "  sql error %u on: %s\n", mysql_errno(&conn), statement.c_str());
			break;
		}
	}
	MYSQL_RES* result = mysql_store_result(&conn);
	return new ResultSet(&conn, result);
}

static std::string scalar(const std::string& q) {
	std::unique_ptr<ResultSet> r(executeQuery(q));
	return r->next() ? r->getString(0) : "";
}

// Run `first` on thread A, `between` on thread B after A's statement returned, then read A's counters.
struct Interleaved { unsigned long long rows, id; };
static Interleaved interleave(const std::string& first, const std::string& between, std::unique_ptr<ResultSet>& out) {
	std::mutex m;
	std::condition_variable cv;
	int stage = 0;
	std::thread other([&] {
		std::unique_lock<std::mutex> l(m);
		cv.wait(l, [&] { return stage == 1; });
		std::unique_ptr<ResultSet> r(executeQuery(between));
		stage = 2;
		cv.notify_all();
	});
	out.reset(executeQuery(first));
	{
		std::unique_lock<std::mutex> l(m);
		stage = 1;
		cv.notify_all();
		cv.wait(l, [&] { return stage == 2; });
	}
	other.join();
	return {out->getRowsAffected(), out->getLastAffectedRow()};
}

// LoginPacketHandler::handleDeleteCharacterMessage (non-API branch), with the forced interleave.
static int handlerDelete(unsigned long long oid, const std::string& between, unsigned long long& seen) {
	const std::string where = " WHERE character_oid = " + std::to_string(oid) + " AND account_id = 9012345 AND galaxy_id = 2";
	std::unique_ptr<ResultSet> inserted;
	seen = interleave("INSERT INTO deleted_characters SELECT *, 0 AS db_deleted FROM characters" + where, between, inserted).rows;
	bool committed = inserted != nullptr && seen == 1;
	int dbDelete = 0;
	if (!committed) {
		std::unique_ptr<ResultSet> existing(executeQuery("SELECT 1 FROM deleted_characters" + where));
		committed = existing->next();
		dbDelete = committed ? 0 : 1;
	}
	if (committed)
		for (const char* table : {"characters_dirty", "characters"})
			std::unique_ptr<ResultSet>(executeQuery(std::string("DELETE FROM ") + table + where));
	return dbDelete;
}

static std::string rows(unsigned long long oid) {
	std::string s;
	for (const char* t : {"characters_dirty", "characters", "deleted_characters"})
		s += (s.empty() ? "" : "/") + scalar(std::string("SELECT COUNT(*) FROM ") + t + " WHERE character_oid = " + std::to_string(oid));
	return s;
}

int main(int argc, char** argv) {
	if (argc != 2 || !mysql_init(&conn) ||
			!mysql_real_connect(&conn, nullptr, "root", nullptr, "swgemu", 0, argv[1], 0)) {
		fprintf(stderr, "connect failed: %s\n", mysql_error(&conn));
		return 2;
	}
	int failures = 0;
	auto check = [&](const char* what, bool ok, const std::string& detail) {
		printf("%s %s: %s\n", ok ? "PASS" : "FAIL", what, detail.c_str());
		failures += !ok;
	};
	const char* row = ",9012345,2,'Gtworeuse','',1,0,'object/creature/player/human_male.iff',NOW())";
	std::unique_ptr<ResultSet>(executeQuery("INSERT INTO characters_dirty VALUES (77777777777200" + std::string(row)));
	std::unique_ptr<ResultSet>(executeQuery("INSERT INTO characters VALUES (77777777777201" + std::string(row)));

	unsigned long long seen = 0;
	int reply = handlerDelete(77777777777200ULL, "SELECT 1", seen);
	check("dirty-only delete refused despite a 1-row SELECT in between",
		reply == 1 && seen == 0 && rows(77777777777200ULL) == "1/0/0",
		"reply " + std::to_string(reply) + ", count " + std::to_string(seen) + ", dirty/saved/deleted " + rows(77777777777200ULL));

	reply = handlerDelete(77777777777201ULL, "SELECT 1 FROM DUAL WHERE FALSE", seen);
	check("saved delete keeps its own count despite a 0-row SELECT in between",
		reply == 0 && seen == 1 && rows(77777777777201ULL) == "0/0/1",
		"reply " + std::to_string(reply) + ", count " + std::to_string(seen) + ", dirty/saved/deleted " + rows(77777777777201ULL));

	// getLastAffectedRow: an INSERT on another auto-increment table must not replace this INSERT's id.
	std::unique_ptr<ResultSet>(executeQuery("CREATE TABLE g2_a (id INT AUTO_INCREMENT PRIMARY KEY) ENGINE=MyISAM"));
	std::unique_ptr<ResultSet>(executeQuery("CREATE TABLE g2_b (id INT AUTO_INCREMENT PRIMARY KEY) ENGINE=MyISAM AUTO_INCREMENT=1000"));
	std::unique_ptr<ResultSet> first;
	Interleaved ids = interleave("INSERT INTO g2_a VALUES ()", "INSERT INTO g2_b VALUES ()", first);
	check("insert id survives another INSERT in between", ids.id == 1 && ids.rows == 1,
		"id " + std::to_string(ids.id) + ", count " + std::to_string(ids.rows));

	mysql_close(&conn);
	printf("%d failure(s)\n", failures);
	return failures ? 1 : 0;
}
