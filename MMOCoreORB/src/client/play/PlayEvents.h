/*
 * PlayEvents.h
 *
 * What the test client saw while playing: every system message, chat line, combat line, object
 * that appeared, and command result, in order. The play action waits on this to check expectations.
 * Each event is also printed as one JSON line starting with "@@EV " when echo is on, so a driver
 * (the DevKit's `swg test`) can read them from stdout between the ordinary log lines.
 * SWG-023: with CORE3_EVENTS_FD=<n> in the environment the event lines go to that descriptor instead, written whole
 * under this class's mutex, so log lines from other threads can never split one. The kit looks for that name in
 * the binary before it asks for it; an older client keeps writing to stdout.
 */

#ifndef PLAYEVENTS_H_
#define PLAYEVENTS_H_

#include <algorithm>
#include <chrono>
#include <cerrno>
#include <cstdlib>
#include <cstring>
#include <cmath>
#include <condition_variable>
#include <functional>
#include <iostream>
#include <map>
#include <mutex>
#include <string>
#include <vector>
#include <unistd.h>

#include "system/lang.h"
#include "engine/util/JSONSerializationType.h"

struct PlayObject {
	uint64 oid = 0;
	uint32 crc = 0;
	float x = 0, z = 0, y = 0;
	uint64 parent = 0;
	std::string name;
	uint32 seq = 0;        // creation order: higher = newer
	uint64 container = 0;  // from UpdateContainmentMessage (inventory, datapad, ship, cell)
	int shipId = -1;       // a ship's short id (SHIP baseline 6), used in ship transforms
	int moves = 0;         // position updates seen
	int64 options = -1;    // SHIP baseline 3 options bitmask
	int64 pvp = -1;        // UpdatePvpStatusMessage bitmask
	int64 faction = -1;
};

class PlayEvents {
	std::mutex mutex;
	std::condition_variable changed;
	std::vector<JSONSerializationType> events;
	std::map<uint64, PlayObject> objects;
	// Messages are handled on several task threads (ZoneClient::processMessage), so an object's baseline can be
	// handled before its SceneObjectCreateMessage. Hold early fields until creation or removal.
	std::map<uint64, std::string> earlyNames;
	std::map<uint64, int> earlyShipIds;
	std::map<uint64, uint64> earlyContainers;
	std::chrono::steady_clock::time_point start = std::chrono::steady_clock::now();
	bool echo = false;
	bool echoObjects = false;
	int eventsFd = eventsFdFromEnv();
	uint32 objectSeq = 0;
	std::map<int, uint64> shipIds;
	std::map<std::string, std::string> vars;

	// Called with mutex held. Another ship may have reused this short ID.
	void forgetShipId(uint64 oid, int id) {
		if (id <= 0) return;
		auto it = shipIds.find(id);
		if (it != shipIds.end() && it->second == oid) shipIds.erase(it);
	}

	static int eventsFdFromEnv() {
		const char* v = getenv("CORE3_EVENTS_FD");
		if (v == nullptr || *v == 0)
			return -1;
		char* end = nullptr;
		long fd = strtol(v, &end, 10);
		return (*end == 0 && fd > 2 && fd < 1024) ? (int)fd : -1;
	}

	// One event line, all of it, on the events descriptor. Called with the mutex held.
	void writeEvent(const std::string& line) {
		const char* p = line.data();
		size_t left = line.size();
		while (left > 0) {
			ssize_t n = ::write(eventsFd, p, left);
			if (n < 0 && errno == EINTR)
				continue;
			if (n <= 0)
				return; // the reader is gone: nothing useful left to do with the event line
			p += n;
			left -= (size_t)n;
		}
	}

public:
	uint64 self = 0;
	uint32 moveCount = 0;
	std::string planet;

	static PlayEvents& instance() {
		static PlayEvents events;
		return events;
	}

	void setEcho(bool on, bool objectsToo) {
		std::lock_guard<std::mutex> lock(mutex);
		echo = on;
		echoObjects = objectsToo;
	}

	// Landing can recreate the pilot on the ground without a separate
	// detach packet. Invalidate only an old, known cockpit. A fresh cell,
	// a passenger chair and a ship travelling between space sectors must
	// retain their containment. Do not synthesize a server message.
	uint64 startScene(uint64 player, const std::string& terrain) {
		std::lock_guard<std::mutex> lock(mutex);
		uint64 oldCockpit = 0;
		if (self == player && planet.rfind("terrain/space_", 0) == 0 &&
				terrain.rfind("terrain/", 0) == 0 && terrain.rfind("terrain/space_", 0) != 0) {
			auto pilot = objects.find(player);
			if (pilot != objects.end() && pilot->second.container != 0) {
				auto ship = objects.find(pilot->second.container);
				if (ship != objects.end() && ship->second.shipId >= 0) {
					oldCockpit = pilot->second.container;
					pilot->second.container = 0;
					if (pilot->second.parent == oldCockpit)
						pilot->second.parent = 0;
				}
			}
		}
		planet = terrain;
		self = player;
		return oldCockpit;
	}

	// Record one event. "text" is what expectations match against.
	void add(const char* kind, JSONSerializationType ev) {
		std::lock_guard<std::mutex> lock(mutex);
		ev["kind"] = kind;
		ev["i"] = events.size();
		ev["ms"] = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - start).count();
		bool quiet = !echoObjects && (strcmp(kind, "object") == 0 || strcmp(kind, "name") == 0 || strcmp(kind, "gone") == 0);
		if (echo && !quiet) {
			std::string line = "@@EV " + ev.dump(-1, ' ', false, JSONSerializationType::error_handler_t::replace);
			if (eventsFd >= 0)
				writeEvent(line + "\n");
			else
				std::cout << line << std::endl;
		}
		events.push_back(std::move(ev));
		changed.notify_all();
	}

	size_t size() {
		std::lock_guard<std::mutex> lock(mutex);
		return events.size();
	}

	// Index of the first event at or after `from` that passes `test`, waiting up to timeoutMs; -1 if none.
	long waitFor(size_t from, const std::function<bool(const JSONSerializationType&)>& test, int timeoutMs) {
		std::unique_lock<std::mutex> lock(mutex);
		auto until = std::chrono::steady_clock::now() + std::chrono::milliseconds(timeoutMs);
		size_t next = from;
		while (true) {
			for (; next < events.size(); ++next) {
				if (test(events[next]))
					return (long) next;
			}
			if (changed.wait_until(lock, until) == std::cv_status::timeout) {
				for (; next < events.size(); ++next) {
					if (test(events[next]))
						return (long) next;
				}
				return -1;
			}
		}
	}

	JSONSerializationType get(size_t i) {
		std::lock_guard<std::mutex> lock(mutex);
		return i < events.size() ? events[i] : JSONSerializationType();
	}

	// ===== Objects the server has shown us =====

	void objectCreated(uint64 oid, uint32 crc, float x, float z, float y) {
		std::string early;
		uint64 earlyParent = 0;
		int earlyId = -1;
		{
			std::lock_guard<std::mutex> lock(mutex);
			PlayObject& o = objects[oid];
			o.oid = oid; o.crc = crc; o.x = x; o.z = z; o.y = y;
			o.seq = ++objectSeq;
			auto ship = earlyShipIds.find(oid);
			if (ship != earlyShipIds.end()) {
				o.shipId = earlyId = ship->second;
				earlyShipIds.erase(ship);
			}
			auto container = earlyContainers.find(oid);
			if (container != earlyContainers.end()) {
				o.container = earlyParent = container->second;
				earlyContainers.erase(container);
			}
			auto it = earlyNames.find(oid);
			if (it != earlyNames.end()) {
				o.name = early = it->second;
				earlyNames.erase(it);
			}
		}
		JSONSerializationType ev;
		ev["oid"] = oid; ev["crc"] = crc; ev["x"] = x; ev["z"] = z; ev["y"] = y;
		add("object", ev);
		if (earlyParent || earlyId >= 0) {
			JSONSerializationType note;
			note["oid"] = oid; note["crc"] = crc;
			if (earlyParent) note["container"] = earlyParent;
			if (earlyId >= 0) note["shipId"] = earlyId;
			add("earlyobject", note);
		}
		if (!early.empty()) {
			JSONSerializationType nev;
			nev["oid"] = oid; nev["name"] = early;
			add("name", nev);
			JSONSerializationType note;   // visible in events.jsonl: how often the name came before the create
			note["oid"] = oid; note["text"] = "name arrived before the create: " + early;
			add("earlyname", note);
		}
	}

	void objectNamed(uint64 oid, const std::string& name) {
		{
			std::lock_guard<std::mutex> lock(mutex);
			auto it = objects.find(oid);
			if (it == objects.end()) {
				earlyNames[oid] = name;   // the create is still being handled on another thread
				return;
			}
			it->second.name = name;
		}
		JSONSerializationType ev;
		ev["oid"] = oid; ev["name"] = name;
		add("name", ev);
	}

	void objectGone(uint64 oid) {
		{
			std::lock_guard<std::mutex> lock(mutex);
			earlyNames.erase(oid);
			earlyContainers.erase(oid);
			auto pending = earlyShipIds.find(oid);
			if (pending != earlyShipIds.end()) {
				forgetShipId(oid, pending->second);
				earlyShipIds.erase(pending);
			}
			auto it = objects.find(oid);
			if (it == objects.end()) return;
			forgetShipId(oid, it->second.shipId);
			objects.erase(it);
		}
		JSONSerializationType ev;
		ev["oid"] = oid;
		add("gone", ev);
	}

	void objectMoved(uint64 oid, float x, float z, float y, uint64 parent, uint32 counter, bool fromServerForSelf) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		if (it != objects.end()) {
			it->second.x = x; it->second.z = z; it->second.y = y; it->second.parent = parent;
		}
		if (oid == self && fromServerForSelf && counter > moveCount)
			moveCount = counter;
	}

	long long nowMs() {
		return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - start).count();
	}

	uint32 seqNow() {
		std::lock_guard<std::mutex> lock(mutex);
		return objectSeq;
	}

	void setVar(const std::string& k, const std::string& v) {
		std::lock_guard<std::mutex> lock(mutex);
		vars[k] = v;
	}

	std::map<std::string, std::string> allVars() {
		std::lock_guard<std::mutex> lock(mutex);
		return vars;
	}

	void objectContained(uint64 oid, uint64 parent, int type) {
		bool mine;
		{
			std::lock_guard<std::mutex> lock(mutex);
			auto it = objects.find(oid);
			if (it != objects.end()) it->second.container = parent;
			else if (oid == self) { PlayObject& o = objects[oid]; o.oid = oid; o.container = parent; }
			else if (parent != 0) earlyContainers[oid] = parent;
			else earlyContainers.erase(oid);
			mine = oid == self;
		}
		if (mine) {
			JSONSerializationType ev;
			ev["parent"] = parent; ev["arrangement"] = type;
			ev["text"] = "inside " + std::to_string(parent) + " (" + nameOf(parent) + ") arrangement " + std::to_string(type);
			add("contained", ev);
		}
	}

	void setOptions(uint64 oid, int64 options) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		if (it != objects.end()) it->second.options = options;
	}

	void setPvp(uint64 oid, int64 pvp, int64 faction) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		if (it != objects.end()) { it->second.pvp = pvp; it->second.faction = faction; }
	}

	int moveCountOf(uint64 oid) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		return it == objects.end() ? 0 : it->second.moves;
	}

	uint32 crcOf(uint64 oid) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		return it == objects.end() ? 0 : it->second.crc;
	}

	uint64 containerOf(uint64 oid) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		return it == objects.end() ? 0 : it->second.container;
	}

	void setShipId(uint64 oid, int id) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		int& slot = it == objects.end() ? earlyShipIds[oid] : it->second.shipId;
		// Zero marks an AI ship awaiting its ID. A late baseline must
		// not replace a real ID already seen in a delta or transform.
		if (id == 0 && slot > 0) return;
		if (slot != id) forgetShipId(oid, slot);
		slot = id;
		if (id > 0) shipIds[id] = oid;
	}

	// A ship transform names the ship by its short id; returns the ship's oid (0 if not known yet).
	uint64 shipMoved(int id, float x, float z, float y) {
		std::lock_guard<std::mutex> lock(mutex);
		auto s = shipIds.find(id);
		if (s == shipIds.end()) {
			// AI ships may move before the delta assigning their real ID arrives.
			// tie an unknown id to the nearest ship still waiting for one.
			// Only when exactly one such ship is within 100 m, so a wrong guess is unlikely.
			PlayObject* best = nullptr;
			int candidates = 0;
			for (auto& kv : objects) {
				PlayObject& o = kv.second;
				if (o.shipId != 0) continue;
				float d = (o.x - x) * (o.x - x) + (o.z - z) * (o.z - z) + (o.y - y) * (o.y - y);
				if (d < 100.f * 100.f) { ++candidates; best = &o; }
			}
			if (candidates != 1) return 0;
			best->shipId = id;
			shipIds[id] = best->oid;
			s = shipIds.find(id);
		}
		auto it = objects.find(s->second);
		if (it != objects.end()) { it->second.x = x; it->second.z = z; it->second.y = y; ++it->second.moves; }
		return s->second;
	}

	uint64 shipOid(int id) {
		std::lock_guard<std::mutex> lock(mutex);
		auto s = shipIds.find(id);
		return s == shipIds.end() ? 0 : s->second;
	}

	void setPosition(uint64 oid, float x, float z, float y) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		if (it != objects.end()) { it->second.x = x; it->second.z = z; it->second.y = y; }
	}

	// Any known object (position ignored), newest first: crc 0 = any, minSeq = created after that point.
	std::vector<PlayObject> find(uint32 crc, uint32 minSeq, bool shipsOnly, uint64 container,
			const std::function<bool(const std::string&)>& nameOk) {
		std::lock_guard<std::mutex> lock(mutex);
		std::vector<PlayObject> out;
		uint64 myShip = 0;
		auto me = objects.find(self);
		if (me != objects.end()) myShip = me->second.container;
		for (auto& kv : objects) {
			const PlayObject& o = kv.second;
			if (o.oid == self || (shipsOnly && o.oid == myShip)) continue;
			if (crc != 0 && o.crc != crc) continue;
			if (o.seq <= minSeq) continue;
			if (shipsOnly && o.shipId < 0) continue;
			if (container != 0 && o.container != container) continue;
			if (nameOk && !nameOk(o.name)) continue;
			out.push_back(o);
		}
		std::sort(out.begin(), out.end(), [](const PlayObject& a, const PlayObject& b) { return a.seq > b.seq; });
		return out;
	}

	bool position(uint64 oid, PlayObject& out) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		if (it == objects.end())
			return false;
		out = it->second;
		return true;
	}

	std::string nameOf(uint64 oid) {
		std::lock_guard<std::mutex> lock(mutex);
		auto it = objects.find(oid);
		return it == objects.end() ? std::string() : it->second.name;
	}

	// Nearby objects, nearest first; filters are optional (crc 0 = any, empty name = any).
	std::vector<PlayObject> nearby(float radius, uint32 crc, const std::function<bool(const std::string&)>& nameOk) {
		std::lock_guard<std::mutex> lock(mutex);
		std::vector<PlayObject> out;
		auto me = objects.find(self);
		if (me == objects.end())
			return out;
		for (auto& kv : objects) {
			const PlayObject& o = kv.second;
			if (o.oid == self || o.parent != 0)
				continue;
			if (crc != 0 && o.crc != crc)
				continue;
			if (nameOk && !nameOk(o.name))
				continue;
			float dx = o.x - me->second.x, dy = o.y - me->second.y;
			if (radius > 0 && dx * dx + dy * dy > radius * radius)
				continue;
			out.push_back(o);
		}
		float mx = me->second.x, my = me->second.y;
		std::sort(out.begin(), out.end(), [mx, my](const PlayObject& a, const PlayObject& b) {
			return (a.x - mx) * (a.x - mx) + (a.y - my) * (a.y - my) < (b.x - mx) * (b.x - mx) + (b.y - my) * (b.y - my);
		});
		return out;
	}
};

#endif /* PLAYEVENTS_H_ */
