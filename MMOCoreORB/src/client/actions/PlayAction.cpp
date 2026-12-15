/*
 * PlayAction.cpp
 *
 * Plays a test script once the character is in the world: slash commands, chat, moving, picking a target,
 * and checks that the server answered as expected. Built for the DevKit's `swg test`.
 *
 *   {"action": "play", "steps": [ ... ], "stdin": false, "settleMs": 2000, "echo": true}
 *
 * Steps (key "do"):
 *   command  {"command": "grantSkill", "args": "combat_marksman_novice", "target": "self"|"target"|<oid>}
 *   say      {"text": "hello"}
 *   wait     {"ms": 1000}
 *   expect   {"match": "regex", "kind": "system"|["system","combat"], "from": "speaker regex", "timeout": 5000, "not": false, "since": "last"|"start"|"mark",
 *             "optional": false, "var": "name", "capture": "name"}   (optional: a probe that never fails; var: set to 1
 *             when it matched; capture: set to the regex's first group in the matching text;
 *             pageVar: save a matched SUI page ID for an exact suiClose expectation)
 *   target   {"oid": 123} | {"crc": 123, "name": "regex", "radius": 64, "timeout": 3000, "label": "..."}   (nearest
 *             match; with a label it is a check: finding nothing counts as a failure)
 *   move     {"x": 0, "y": 0, "z": 5, "speed": 5, "label": "..."}   (walks there in short hops; fails, and counts,
 *             when the server puts us back somewhere else)
 *   where    {}   (reports own position and planet)
 *   objects  {"radius": 64, "name": "regex", "crc": 0, "max": 40}
 *   mark     {}   (later expectations only look at events after this point)
 *   note     {"text": "..."}
 *   quit     {}   (stdin mode: stop reading)
 *   tidy     {"name": "regex", "keep": 0}   (destroy matching inventory items, all but the first "keep")
 *   find     {"crc": 0, "name": "regex", "since": "mark", "ship": false, "in": "self"|<oid>, "var": "scd", "target": false,
 *             "timeout": 5000}   any known object (inventory, datapad, space), newest first; sets {var} for later steps
 *   use      {"target": ..., "radial": 20}   radial menu pick (ObjectMenuSelect; 20 = use)
 *   sui      {"pick": "regex" | "index": n, "button": 0, "timeout": 8000}   answer the first matching window
 *            "since":"mark" with "match" can select a dialog left open across another command
 *            {"input": "text", ...}   answer an input box with this text instead of a row
 *   ship     {"timeout": 15000}   wait until we sit in a ship; sets {ship}
 *   fly      {"forward": 300 | "x","z","y" | "toward": "target", "stop": 150, "speed": 60, "maxMs": 60000}
 *   fire     {"weapon": 0, "count": 10, "intervalMs": 400, "component": 255, "chase": 0, "speed": 80}   shoot at the
 *             target ship (stops early when it is gone; "chase": keep within that many metres of it)
 *
 * Any step may carry "unless": "var" (skip once {var} is known) or "if": "var"; find takes "optional": true.
 * "{name}" in any step is replaced by a value a find/ship step stored.
 *
 * Every event the server sends and every step result is printed as "@@EV {json}". With "stdin": true the action
 * keeps reading one JSON step per line from standard input after the scripted steps, until "quit" or end of input.
 */

#include <cmath>
#include <fstream>
#include <iostream>
#include <regex>
#include <string>

#include "client/ActionBase.h"
#include "client/ActionResult.h"
#include "client/ActionManager.h"
#include "client/ClientCore.h"
#include "client/zone/Zone.h"
#include "client/play/PlayEvents.h"
#include "server/zone/packets/object/ObjectControllerMessage.h"

class PlayAction : public ActionBase {
	ActionResult result;
	bool skipped = false;

	JSONSerializationType steps = JSONSerializationType::array();
	bool readStdin = false;
	bool echo = true;
	bool echoObjects = false;
	int settleMs = 2000;

	// state while playing
	uint32 actionCounter = 0;
	uint64 target = 0;
	size_t cursor = 0;
	int passed = 0;
	int failed = 0;
	int stepNo = 0;
	bool quit = false;
	JSONSerializationType failures = JSONSerializationType::array();
	uint32 markSeq = 0;
	size_t markCursor = 0;   // event index at the last "mark" (expect "since": "mark")
	float heading = 0;   // ship yaw (radians), kept between fly steps

public:
	PlayAction() {
		setLogLevel(Logger::INFO);
		setLoggingName("Play");
	}

	const char* getName() const override {
		return "play";
	}

	bool needsZone() const override {
		return true;
	}

	static Vector<ActionBase*> fromArgs(const Vector<String>& args, int startIndex, int& consumed) {
		Vector<ActionBase*> out;
		consumed = 0;
		PlayAction* me = nullptr;
		int i = startIndex;
		while (i < args.size()) {
			if (args.get(i) == "--play" && i + 1 < args.size()) {
				if (me == nullptr) me = new PlayAction();
				std::ifstream file(args.get(i + 1).toCharArray());
				if (file.is_open()) {
					JSONSerializationType json;
					file >> json;
					me->configure(json.is_array() ? JSONSerializationType{{"steps", json}} : json);
				} else {
					System::err << "ERROR: cannot read play file " << args.get(i + 1) << endl;
					exit(1);
				}
				consumed += 2; i += 2;
			} else if (args.get(i) == "--play-stdin") {
				if (me == nullptr) me = new PlayAction();
				me->readStdin = true;
				consumed += 1; i += 1;
			} else {
				break;
			}
		}
		if (me != nullptr) out.add(me);
		return out;
	}

	static ActionBase* fromJSON(const JSONSerializationType& config) {
		PlayAction* me = new PlayAction();
		me->configure(config);
		return me;
	}

	void configure(const JSONSerializationType& config) {
		if (config.contains("steps") && config["steps"].is_array()) steps = config["steps"];
		if (config.contains("stdin")) readStdin = config["stdin"].get<bool>();
		if (config.contains("echo")) echo = config["echo"].get<bool>();
		if (config.contains("echoObjects")) echoObjects = config["echoObjects"].get<bool>();
		if (config.contains("settleMs")) settleMs = config["settleMs"].get<int>();
	}

	void run(ClientCore& core) override {
		PlayEvents& events = PlayEvents::instance();
		events.setEcho(echo, echoObjects);

		if (core.zone == nullptr || !core.zone->isConnected()) {
			result.setError("No zone connection", 1);
			return;
		}

		if (!core.zone->waitForSceneReady(ClientCore::getZoneTimeout() * 1000)) {
			result.setError("Zone scene timeout", 2);
			return;
		}

		events.self = core.selectedCharacterOid;

		JSONSerializationType ready;
		ready["oid"] = core.selectedCharacterOid;
		ready["planet"] = events.planet;
		ready["text"] = "in the world";
		events.add("ready", ready);

		Thread::sleep(settleMs);
		cursor = events.size();

		for (auto& step : steps) {
			if (quit || !core.zone->isConnected()) break;
			runStep(core, step);
		}

		if (readStdin) {
			std::string line;
			while (!quit && core.zone->isConnected() && std::getline(std::cin, line)) {
				if (line.empty()) continue;
				JSONSerializationType step;
				try {
					step = JSONSerializationType::parse(line);
				} catch (...) {
					JSONSerializationType bad;
					bad["ok"] = false;
					bad["text"] = "not JSON: " + line;
					events.add("step", bad);
					continue;
				}
				runStep(core, step);
			}
		}

		JSONSerializationType done;
		done["passed"] = passed;
		done["failed"] = failed;
		done["failures"] = failures;
		done["connected"] = core.zone->isConnected();
		done["text"] = std::to_string(passed) + " passed, " + std::to_string(failed) + " failed";
		events.add("done", done);

		if (!core.zone->isConnected()) {
			result.setError("Lost the zone connection", 3);
		} else if (failed > 0) {
			result.setError(String::valueOf(failed) + " expectation(s) failed", 4);
		} else {
			result.setSuccess();
		}
	}

private:
	static std::string s(const JSONSerializationType& step, const char* key, const std::string& def = "") {
		if (!step.contains(key)) return def;
		const auto& v = step[key];
		return v.is_string() ? v.get<std::string>() : v.dump();
	}

	static double num(const JSONSerializationType& step, const char* key, double def) {
		if (!step.contains(key) || !step[key].is_number()) return def;
		return step[key].get<double>();
	}

	void report(const JSONSerializationType& step, bool ok, const std::string& text, JSONSerializationType extra = JSONSerializationType::object()) {
		extra["step"] = stepNo;
		extra["do"] = s(step, "do");
		extra["ok"] = ok;
		extra["text"] = text;
		if (step.contains("id")) extra["id"] = step["id"];
		PlayEvents::instance().add("step", extra);
	}

	// "{name}" -> a value stored by find / ship
	static JSONSerializationType withVars(const JSONSerializationType& step) {
		std::string d = step.dump();
		if (d.find('{', 1) == std::string::npos) return step;
		for (auto& kv : PlayEvents::instance().allVars()) {
			std::string key = "{" + kv.first + "}";
			for (size_t at; (at = d.find(key)) != std::string::npos;) d.replace(at, key.size(), kv.second);
		}
		return JSONSerializationType::parse(d);
	}

	void runStep(ClientCore& core, const JSONSerializationType& rawStep) {
		++stepNo;
		JSONSerializationType step = withVars(rawStep);
		std::string what = s(step, "do");
		// "unless": "scd" skips the step once {scd} is known; "if": "scd" runs it only then
		auto vars = PlayEvents::instance().allVars();
		auto known = [&](const std::string& k) { auto it = vars.find(k); return it != vars.end() && !it->second.empty(); };
		if (step.contains("unless") && known(s(step, "unless"))) { report(step, true, "skipped (" + s(step, "unless") + " known)"); return; }
		if (step.contains("if") && !known(s(step, "if"))) { report(step, true, "skipped (" + s(step, "if") + " not known)"); return; }
		try {
			if (what == "command") doCommand(core, step);
			else if (what == "say") doSay(core, step);
			else if (what == "wait") { Thread::sleep((int) num(step, "ms", 1000)); report(step, true, "waited"); }
			else if (what == "expect") doExpect(step);
			else if (what == "target") doTarget(core, step);
			else if (what == "move") doMove(core, step);
			else if (what == "where") doWhere(step);
			else if (what == "objects") doObjects(step);
			else if (what == "mark") { cursor = markCursor = PlayEvents::instance().size(); markSeq = PlayEvents::instance().seqNow(); report(step, true, "mark"); }
			else if (what == "find") doFind(core, step);
			else if (what == "tidy") doTidy(core, step);
			else if (what == "use") doUse(core, step);
			else if (what == "sui") doSui(core, step);
			else if (what == "ship") doShip(step);
			else if (what == "fly") doFly(core, step);
			else if (what == "fire") doFire(core, step);
			else if (what == "note") report(step, true, s(step, "text"));
			else if (what == "quit") { quit = true; report(step, true, "bye"); }
			else report(step, false, "unknown step: " + what);
		} catch (std::exception& e) {
			report(step, false, std::string("step error: ") + e.what());
		} catch (Exception& e) {
			report(step, false, std::string("step error: ") + e.getMessage().toCharArray());
		}
	}

	uint64 resolveTarget(const JSONSerializationType& step) {
		if (!step.contains("target")) return target;
		const auto& t = step["target"];
		if (t.is_number()) return t.get<uint64>();
		std::string v = t.get<std::string>();
		if (v == "self") return PlayEvents::instance().self;
		if (v == "none") return 0;
		if (v == "target") return target;
		return std::stoull(v);
	}

	void sendCommand(ClientCore& core, const std::string& name, const std::string& args, uint64 targetOid) {
		String lower = String(name.c_str()).toLowerCase();
		if (lower.beginsWith("/")) lower = lower.subString(1);

		BaseMessage* msg = new ObjectControllerMessage(core.selectedCharacterOid, 0x23, 0x116);
		msg->insertInt(++actionCounter);
		msg->insertInt(lower.hashCode());
		msg->insertLong(targetOid);
		msg->insertUnicode(UnicodeString(args.c_str()));
		core.zone->getZoneClient()->sendMessage(msg);
	}

	void doCommand(ClientCore& core, const JSONSerializationType& step) {
		std::string name = s(step, "command");
		std::string args = s(step, "args");
		uint64 t = resolveTarget(step);
		cursor = PlayEvents::instance().size();
		sendCommand(core, name, args, t);
		JSONSerializationType extra;
		extra["command"] = name;
		extra["args"] = args;
		extra["target"] = t;
		extra["count"] = actionCounter;
		report(step, true, "/" + name + (args.empty() ? "" : " " + args), extra);
	}

	void doSay(ClientCore& core, const JSONSerializationType& step) {
		std::string text = s(step, "text");
		cursor = PlayEvents::instance().size();
		// spatialchatinternal: target, chat type, mood, flags, language, text
		sendCommand(core, "spatialchatinternal", "0 0 0 0 1 " + text, 0);
		report(step, true, "said " + text);
	}

	void doExpect(const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		std::string pattern = s(step, "match");
		std::regex re(pattern, std::regex::ECMAScript | std::regex::icase);
		std::vector<std::string> kinds;
		if (step.contains("kind")) {
			if (step["kind"].is_array()) for (auto& k : step["kind"]) kinds.push_back(k.get<std::string>());
			else kinds.push_back(step["kind"].get<std::string>());
		}
		bool negate = step.contains("not") && step["not"].get<bool>();
		int timeout = (int) num(step, "timeout", negate ? 3000 : 5000);
		size_t from = s(step, "since") == "start" ? 0 : s(step, "since") == "mark" ? markCursor : cursor;
		// "from": regex on the speaker's name (chat events carry fromName), e.g. "^(?!Testkit)" for anyone else
		std::string fromPattern = s(step, "from");
		std::regex fromRe(fromPattern.empty() ? std::string(".*") : fromPattern, std::regex::ECMAScript | std::regex::icase);

		auto test = [&](const JSONSerializationType& ev) {
			std::string kind = ev.value("kind", "");
			if (kind == "step" || kind == "object" || kind == "name" || kind == "gone") return false;
			if (!kinds.empty() && std::find(kinds.begin(), kinds.end(), kind) == kinds.end()) return false;
			if (!fromPattern.empty() && !std::regex_search(ev.value("fromName", std::string()), fromRe)) return false;
			std::string text = ev.value("text", "");
			return std::regex_search(text, re);
		};

		long hit = events.waitFor(from, test, timeout);
		bool ok = negate ? hit < 0 : hit >= 0;
		JSONSerializationType extra;
		extra["match"] = pattern;
		if (hit >= 0) extra["event"] = events.get(hit);
		std::string label = s(step, "label", (negate ? "no " : "") + pattern);
		std::string var = s(step, "var");
		if (!var.empty()) events.setVar(var, ok ? "1" : "");
		std::string pageVar = s(step, "pageVar");
		if (!pageVar.empty()) {
			bool hasPage = hit >= 0 && !negate && extra["event"].contains("page");
			events.setVar(pageVar, hasPage ? std::to_string(extra["event"]["page"].get<int>()) : "");
		}
		// "capture": store the match's first group (or the whole match) in {capture}, e.g. a resource's name.
		std::string capture = s(step, "capture");
		if (!capture.empty() && hit >= 0 && !negate) {
			std::smatch m;
			std::string text = events.get(hit).value("text", std::string());
			if (std::regex_search(text, m, re))
				events.setVar(capture, m.size() > 1 ? m[1].str() : m[0].str());
		}
		if (step.contains("optional") && step["optional"].get<bool>()) {   // a probe: remembered in {var}, never a failure
			report(step, true, std::string(ok ? "yes: " : "no: ") + label, extra);
			return;
		}
		if (ok) ++passed;
		else {
			++failed;
			failures.push_back(label);
		}
		report(step, ok, (ok ? "PASS " : "FAIL ") + label, extra);
	}

	// Tell the server what we have targeted (TargetUpdate, 0x126): commands such as /kill read it from there.
	void sendTarget(ClientCore& core, uint64 oid) {
		BaseMessage* msg = new ObjectControllerMessage(core.selectedCharacterOid, 0x23, 0x126);
		msg->insertLong(oid);
		core.zone->getZoneClient()->sendMessage(msg);
	}

	void doTarget(ClientCore& core, const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		if (step.contains("oid")) {
			target = step["oid"].is_string() ? std::stoull(step["oid"].get<std::string>()) : step["oid"].get<uint64>();
			sendTarget(core, target);
			report(step, true, "target " + std::to_string(target) + " " + events.nameOf(target), {{"target", target}});
			return;
		}
		uint32 crc = (uint32) num(step, "crc", 0);
		std::string name = s(step, "name");
		std::regex re(name.empty() ? std::string(".*") : name, std::regex::ECMAScript | std::regex::icase);
		float radius = (float) num(step, "radius", 64);
		int timeout = (int) num(step, "timeout", 3000);

		// the object may still be on its way (a spawn just asked for), so look again until the timeout
		auto until = std::chrono::steady_clock::now() + std::chrono::milliseconds(timeout);
		while (true) {
			auto found = events.nearby(radius, crc, [&](const std::string& n) { return name.empty() || std::regex_search(n, re); });
			if (!found.empty()) {
				target = found[0].oid;
				sendTarget(core, target);
				JSONSerializationType extra;
				extra["target"] = target;
				extra["name"] = found[0].name;
				extra["crc"] = found[0].crc;
				std::string text = "target " + std::to_string(target) + " " + found[0].name;
				if (step.contains("label")) { ++passed; text = "PASS " + s(step, "label") + ": " + text; }
				report(step, true, text, extra);
				return;
			}
			if (std::chrono::steady_clock::now() >= until) break;
			Thread::sleep(250);
		}
		std::string miss = "nothing to target within " + std::to_string((int) radius) + "m" + (name.empty() ? "" : " named " + name);
		if (step.contains("label")) {   // a labelled target is a check: finding nothing fails the run
			++failed;
			failures.push_back(s(step, "label"));
			miss = "FAIL " + s(step, "label") + ": " + miss;
		}
		report(step, false, miss);
	}

	// Client movement clock: ms since the play action began, plus 1 s so the first update clears MIN_DELTA
	// (the server resets its copy to 0 when the character is selected). Never goes backwards.
	uint32 moveStamp() {
		static const auto start = std::chrono::steady_clock::now();
		auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - start).count();
		return (uint32) (ms + 1000);
	}

	void doMove(ClientCore& core, const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		PlayObject me;
		if (!events.position(events.self, me)) {
			report(step, false, "own position unknown");
			return;
		}
		if (me.parent != 0) {
			// indoors the server wants DataTransformWithParent (cell-local coordinates); not supported yet
			++failed;
			failures.push_back(s(step, "label", "move (indoors)"));
			report(step, false, "inside cell " + std::to_string(me.parent) + ": move only works outdoors");
			return;
		}
		float tx = (float) num(step, "x", me.x), ty = (float) num(step, "y", me.y), tz = (float) num(step, "z", me.z);
		float speed = (float) num(step, "speed", 5.0);
		const int hopMs = 250;
		float hop = speed * hopMs / 1000.f;
		float x = me.x, y = me.y, z = me.z;
		cursor = events.size();

		while (true) {
			float dx = tx - x, dy = ty - y;
			float dist = std::sqrt(dx * dx + dy * dy);
			float moving = dist > hop ? speed : 0.f;
			if (dist > hop) { x += dx / dist * hop; y += dy / dist * hop; z += (tz - z) * hop / dist; }
			else { x = tx; y = ty; z = tz; }

			float yaw = std::atan2(dx, dy);
			// DataTransform (0x71): client timestamp (ms), movement counter, direction, position, speed. The
			// timestamp is the int that ends the object-controller header, written as 0 by the constructor:
			// byte 22 of the message, offset 26 for insertInt(offset, ..), which counts 4 bytes of buffer header
			// (BaseLineMessage::setSize patches byte 19 the same way, as 23). The server drops updates less than
			// 200 ms after the previous one (Transform::MIN_DELTA), so a 0 there meant every update was dropped.
			BaseMessage* msg = new ObjectControllerMessage(core.selectedCharacterOid, 0x23, 0x71);
			msg->insertInt(26, moveStamp());
			msg->insertInt(++events.moveCount);
			msg->insertFloat(0.f);
			msg->insertFloat(std::sin(yaw / 2));
			msg->insertFloat(0.f);
			msg->insertFloat(std::cos(yaw / 2));
			msg->insertFloat(x);
			msg->insertFloat(z);
			msg->insertFloat(y);
			msg->insertFloat(moving);
			core.zone->getZoneClient()->sendMessage(msg);
			events.objectMoved(events.self, x, z, y, 0, 0, false);

			if (moving == 0.f) break;
			Thread::sleep(hopMs);
		}
		// The server only answers our own movement when it rejects it (a bounce-back teleport), so give it a
		// moment and check it left us where we walked.
		Thread::sleep(750);
		PlayObject now;
		events.position(events.self, now);
		float off = std::sqrt((now.x - x) * (now.x - x) + (now.y - y) * (now.y - y));
		JSONSerializationType extra;
		extra["x"] = now.x; extra["y"] = now.y; extra["z"] = now.z;
		if (off > 2.f) {
			++failed;   // a move the server refused leaves every later step in the wrong place
			failures.push_back(s(step, "label", "move to " + std::to_string((int) x) + " " + std::to_string((int) y)));
			report(step, false, "server put us back at " + std::to_string((int) now.x) + " " + std::to_string((int) now.y)
				+ " (walked to " + std::to_string((int) x) + " " + std::to_string((int) y) + ")", extra);
			return;
		}
		report(step, true, "walked to " + std::to_string((int) x) + " " + std::to_string((int) y), extra);
	}


	// ===== objects anywhere, radial menus, SUI windows =====

	void doFind(ClientCore& core, const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		uint32 crc = (uint32) num(step, "crc", 0);
		std::string name = s(step, "name");
		std::regex re(name.empty() ? std::string(".*") : name, std::regex::ECMAScript | std::regex::icase);
		uint32 minSeq = s(step, "since") == "mark" ? markSeq : 0;
		bool ships = step.contains("ship") && step["ship"].get<bool>();
		uint64 in = 0;
		if (step.contains("in")) {
			std::string v = s(step, "in");
			in = v == "self" ? events.self : v == "ship" ? shipOrContainer() : std::stoull(v);
		}
		int timeout = (int) num(step, "timeout", 5000);
		auto until = std::chrono::steady_clock::now() + std::chrono::milliseconds(timeout);
		while (true) {
			auto found = events.find(crc, minSeq, ships, in, [&](const std::string& n) { return name.empty() || std::regex_search(n, re); });
			if (!found.empty()) {
				const PlayObject& o = found[0];
				std::string var = s(step, "var");
				if (!var.empty()) events.setVar(var, std::to_string(o.oid));
				if (step.contains("target") && step["target"].get<bool>()) { target = o.oid; sendTarget(core, target); }
				JSONSerializationType extra;
				extra["oid"] = o.oid; extra["crc"] = o.crc; extra["name"] = o.name; extra["container"] = o.container;
				if (o.shipId >= 0) extra["shipId"] = o.shipId;
				report(step, true, "found " + std::to_string(o.oid) + " " + o.name + (var.empty() ? "" : " as {" + var + "}"), extra);
				return;
			}
			if (std::chrono::steady_clock::now() >= until) break;
			Thread::sleep(250);
		}
		if (step.contains("optional") && step["optional"].get<bool>()) {
			report(step, true, "nothing found (optional)");
			return;
		}
		// a find that fails is a failed expectation: later steps would act on nothing
		++failed;
		std::string label = s(step, "label", "find " + (name.empty() ? "crc " + std::to_string(crc) : name));
		failures.push_back(label);
		report(step, false, "FAIL " + label + ": nothing found");
	}

	// tidy {"name": "regex", "keep": 0}: destroy items in the tester's inventory (not datapad) whose name matches (all but the first
	// "keep"), with /serverDestroyObject like the real client. For scenarios that leave items behind on every run.
	void doTidy(ClientCore& core, const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		std::string name = s(step, "name");
		if (name.empty()) {
			report(step, false, "tidy needs a name");
			return;
		}
		std::regex re(name, std::regex::ECMAScript | std::regex::icase);
		size_t keep = (size_t) num(step, "keep", 0);
		// only items straight in the tester's own inventory (never the datapad: companion devices live there)
		const uint32 inventoryCrc = 963242043; // object/tangible/inventory/shared_character_inventory.iff
		auto items = [&]() {
			std::vector<uint64> out;
			for (const PlayObject& o : events.find(0, 0, false, 0, [&](const std::string& n) { return std::regex_search(n, re); }))
				if (o.container != 0 && events.containerOf(o.container) == events.self && events.crcOf(o.container) == inventoryCrc)
					out.push_back(o.oid);
			return out;
		};
		// inventory contents arrive some seconds after login: wait for the first match (up to "timeout"), then once more
		auto until = std::chrono::steady_clock::now() + std::chrono::milliseconds((int) num(step, "timeout", 10000));
		while (items().empty() && std::chrono::steady_clock::now() < until) Thread::sleep(250);
		Thread::sleep(1000);
		auto found = items();
		size_t seen = 0, destroyed = 0;
		for (uint64 oid : found) {
			if (seen++ < keep) continue;
			sendCommand(core, "serverDestroyObject", "", oid);
			++destroyed;
			Thread::sleep(400); // faster and the server drops some (command queue)
		}
		report(step, true, "tidy " + name + ": destroyed " + std::to_string(destroyed) + ", kept " + std::to_string(std::min(seen, keep)));
	}

	void doUse(ClientCore& core, const JSONSerializationType& step) {
		uint64 oid = resolveTarget(step);
		int radial = (int) num(step, "radial", 20);
		cursor = PlayEvents::instance().size();
		BaseMessage* msg = new BaseMessage();
		msg->insertShort(3);
		msg->insertInt(0x7CA18726); // ObjectMenuSelectMessage
		msg->insertLong(oid);
		msg->insertByte((uint8) radial);
		core.zone->getZoneClient()->sendMessage(msg);
		report(step, true, "radial " + std::to_string(radial) + " on " + std::to_string(oid) + " " + PlayEvents::instance().nameOf(oid));
	}

	void doSui(ClientCore& core, const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		int timeout = (int) num(step, "timeout", 8000);
		// "match": answer the first window whose text matches (a terminal can open two at once, e.g. the slot
		// machine's payout table and its game window); without it, the first window that came.
		std::string match = s(step, "match");
		std::regex matchRe(match.empty() ? std::string(".*") : match, std::regex::ECMAScript | std::regex::icase);
		// A command advances cursor even if the player still has a dialog open.
		// Only go back to the mark for a deliberately named window.
		size_t from = !match.empty() && s(step, "since") == "mark" ? markCursor : cursor;
		long hit = events.waitFor(from, [&](const JSONSerializationType& ev) {
			return ev.value("kind", "") == "sui" && (match.empty() || std::regex_search(ev.value("text", std::string()), matchRe));
		}, timeout);
		if (hit < 0) {
			++failed;
			failures.push_back(s(step, "label", "a SUI window opens"));
			report(step, false, "FAIL no SUI window came");
			return;
		}
		JSONSerializationType page = events.get(hit);
		// "input": answer an input box (the text is the only return value).
		bool hasInput = step.contains("input");
		std::string input = s(step, "input");
		int index = (int) num(step, "index", hasInput ? 0 : -1);
		std::string pick = s(step, "pick");
		if (!pick.empty()) {
			std::regex re(pick, std::regex::ECMAScript | std::regex::icase);
			const auto& rows = page["rows"];
			for (size_t i = 0; i < rows.size(); ++i)
				if (std::regex_search(rows[i].get<std::string>(), re)) { index = (int) i; break; }
		}
		if (index < 0) {
			++failed;
			failures.push_back(s(step, "label", "SUI row " + pick));
			report(step, false, "FAIL no row matching " + pick + " in: " + page.value("text", std::string()), {{"page", page}});
			return;
		}
		int button = (int) num(step, "button", 0);
		cursor = events.size();
		BaseMessage* msg = new BaseMessage();
		msg->insertShort(4);
		msg->insertInt(0x092D3564); // SuiEventNotification
		msg->insertInt(page["page"].get<int>());
		msg->insertInt(button);
		msg->insertInt(1);
		msg->insertInt(1);
		msg->insertUnicode(UnicodeString((hasInput ? input : std::to_string(index)).c_str()));
		core.zone->getZoneClient()->sendMessage(msg);
		if (hasInput) {
			report(step, true, "SUI " + std::to_string(page["page"].get<int>()) + " input \"" + input + "\"");
			return;
		}
		std::string row = index < (int) page["rows"].size() ? page["rows"][index].get<std::string>() : "";
		report(step, true, "SUI " + std::to_string(page["page"].get<int>()) + " picked " + std::to_string(index) + " " + row);
	}

	// ===== space =====

	void doShip(const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		int timeout = (int) num(step, "timeout", 15000);
		auto until = std::chrono::steady_clock::now() + std::chrono::milliseconds(timeout);
		while (true) {
			PlayObject o;
			uint64 ship = pilotedShip(o);
			// "atmo": true accepts a ship over a ground zone (atmospheric flight)
			bool inSpace = events.planet.find("space_") != std::string::npos || isAtmo(step);
			if (inSpace && ship != 0) {
				events.setVar("ship", std::to_string(ship));
				report(step, true, "piloting ship " + std::to_string(ship) + " id " + std::to_string(o.shipId) + " at "
						+ std::to_string((int) o.x) + " " + std::to_string((int) o.z) + " " + std::to_string((int) o.y),
						{{"ship", ship}, {"shipId", o.shipId}, {"x", o.x}, {"z", o.z}, {"y", o.y}, {"options", o.options},
						 {"pvp", o.pvp}, {"faction", o.faction}});
				return;
			}
			if (std::chrono::steady_clock::now() >= until) break;
			Thread::sleep(250);
		}
		++failed;
		failures.push_back(s(step, "label", "sitting in a ship"));
		report(step, false, "FAIL not in a ship (scene " + events.planet + ", container " + std::to_string(events.containerOf(events.self)) + ")");
	}

	static void packShort(BaseMessage* msg, float v, float scale) {
		float c = std::max(-32767.f, std::min(32767.f, v * scale));
		msg->insertShort((uint16) (int16) c);
	}

	void sendShipTransform(ClientCore& core, int shipId, float x, float z, float y, float yaw, float speed) {
		BaseMessage* msg = new BaseMessage();
		msg->insertShort(8);
		msg->insertInt(0x76026FB9);
		msg->insertShort((uint16) shipId);
		msg->insertByte((uint8) (int8) (std::cos(yaw / 2) * 127)); // W
		msg->insertByte(0);                                        // X
		msg->insertByte((uint8) (int8) (std::sin(yaw / 2) * 127)); // Y (up axis)
		msg->insertByte(0);                                        // Z
		const float pos = 32767.f / 8000.f;
		packShort(msg, x, pos);
		packShort(msg, z, pos);
		packShort(msg, y, pos);
		packShort(msg, speed, 32767.f / 512.f);
		msg->insertShort(0);  // velocity direction (packed unit vector)
		msg->insertByte(0); msg->insertByte(0); msg->insertByte(0);
		msg->insertInt((uint32) (PlayEvents::instance().nowMs() + 1000));
		core.zone->getZoneClient()->sendMessage(msg);
	}

	static bool isAtmo(const JSONSerializationType& step) {
		return step.contains("atmo") && step["atmo"].is_boolean() && step["atmo"].get<bool>();
	}

	uint64 shipOrContainer() {
		PlayObject o;
		uint64 ship = pilotedShip(o);
		return ship != 0 ? ship : PlayEvents::instance().containerOf(PlayEvents::instance().self);
	}

	bool atmoFlight = false;   // set by a "ship" or "fly" step with "atmo": true

	bool myShip(PlayObject& ship) {
		PlayEvents& events = PlayEvents::instance();
		if (!atmoFlight && events.planet.find("space_") == std::string::npos) return false;   // a ground scene: no ship, whatever we last knew
		return pilotedShip(ship) != 0;
	}

	// The ship we fly: our container for a fighter; for a ship with an interior (POB) we sit in its pilot station,
	// which is in a cell of the ship, so walk up the containers to the first object with a ship id.
	uint64 pilotedShip(PlayObject& ship) {
		PlayEvents& events = PlayEvents::instance();
		uint64 oid = events.containerOf(events.self);
		for (int depth = 0; oid != 0 && depth < 4; ++depth) {
			if (events.position(oid, ship) && ship.shipId >= 0) return oid;
			oid = events.containerOf(oid);
		}
		return 0;
	}

	void doFly(ClientCore& core, const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		atmoFlight = isAtmo(step);
		PlayObject ship;
		if (!myShip(ship)) {
			++failed; failures.push_back("fly: not in a ship");
			report(step, false, "FAIL not in a ship");
			return;
		}
		float x = ship.x, z = ship.z, y = ship.y;
		float speed = (float) num(step, "speed", 60);
		bool toward = s(step, "toward") == "target";
		float stop = (float) num(step, "stop", 150);
		float tx, tz, ty;
		if (step.contains("forward")) {
			float d = (float) num(step, "forward", 300);
			tx = x + std::sin(heading) * d; ty = y + std::cos(heading) * d; tz = z;
		} else {
			tx = (float) num(step, "x", x); tz = (float) num(step, "z", z); ty = (float) num(step, "y", y);
		}
		int maxMs = (int) num(step, "maxMs", 60000);
		const int hopMs = 250;
		cursor = events.size();
		size_t from = cursor;
		long long t0 = events.nowMs();
		float travelled = 0;
		while (events.nowMs() - t0 < maxMs) {
			if (toward) {
				PlayObject t;
				if (!events.position(target, t)) break;
				tx = t.x; tz = t.z; ty = t.y;
			}
			float dx = tx - x, dz = tz - z, dy = ty - y;
			float dist = std::sqrt(dx * dx + dz * dz + dy * dy);
			if (toward && dist <= stop) break;
			if (std::fabs(dx) + std::fabs(dy) > 0.01f) heading = std::atan2(dx, dy);
			float hop = speed * hopMs / 1000.f;
			bool last = !toward && dist <= hop;
			if (last) { x = tx; z = tz; y = ty; }
			else { x += dx / dist * hop; z += dz / dist * hop; y += dy / dist * hop; }
			travelled += last ? dist : hop;
			sendShipTransform(core, ship.shipId, x, z, y, heading, last ? 0.f : speed);
			events.setPosition(ship.oid, x, z, y);
			if (last) break;
			Thread::sleep(hopMs);
		}
		sendShipTransform(core, ship.shipId, x, z, y, heading, 0.f);
		Thread::sleep(600);
		// the server sends our own ship back only when it disagrees (out of bounds, too far in one step)
		int resyncs = 0;
		for (size_t i = from; i < events.size(); ++i)
			if (events.get(i).value("kind", "") == "shipsync") ++resyncs;
		JSONSerializationType ev;
		ev["x"] = x; ev["z"] = z; ev["y"] = y; ev["metres"] = travelled; ev["resyncs"] = resyncs;
		ev["text"] = "flew " + std::to_string((int) travelled) + "m to " + std::to_string((int) x) + " " + std::to_string((int) z)
				+ " " + std::to_string((int) y) + " resyncs=" + std::to_string(resyncs);
		events.add("flight", ev);
		report(step, true, ev["text"].get<std::string>(), ev);
	}

	void doFire(ClientCore& core, const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		PlayObject ship, t;
		if (!myShip(ship) || !events.position(target, t)) {
			++failed; failures.push_back("fire: no ship or no target");
			report(step, false, "FAIL no ship or no target position");
			return;
		}
		int weapon = (int) num(step, "weapon", 0);
		int count = (int) num(step, "count", 10);
		int interval = (int) num(step, "intervalMs", 400);
		int component = (int) num(step, "component", 255);
		cursor = events.size();
		int shots = 0;
		float startDist = std::sqrt((t.x - ship.x) * (t.x - ship.x) + (t.z - ship.z) * (t.z - ship.z) + (t.y - ship.y) * (t.y - ship.y));
		int movesStart = events.moveCountOf(target);
		float chase = (float) num(step, "chase", 0);
		float chaseSpeed = (float) num(step, "speed", 80);
		bool gone = false;
		for (; shots < count; ++shots) {
			if (!myShip(ship)) break;
			if (!events.position(target, t)) { gone = true; break; }
			float dx = t.x - ship.x, dz = t.z - ship.z, dy = t.y - ship.y;
			float dist = std::sqrt(dx * dx + dz * dz + dy * dy);
			if (dist < 0.1f) dist = 0.1f;
			if (chase > 0 && dist > chase) {   // close in before the shot
				float hop = std::min(dist - chase, chaseSpeed * interval / 1000.f);
				float nx = ship.x + dx / dist * hop, nz = ship.z + dz / dist * hop, ny = ship.y + dy / dist * hop;
				heading = std::atan2(dx, dy);
				sendShipTransform(core, ship.shipId, nx, nz, ny, heading, chaseSpeed);
				events.setPosition(ship.oid, nx, nz, ny);
				ship.x = nx; ship.z = nz; ship.y = ny;
				dx = t.x - ship.x; dz = t.z - ship.z; dy = t.y - ship.y;
				dist = std::max(0.1f, std::sqrt(dx * dx + dz * dz + dy * dy));
			}
			const float pos = 32767.f / 8000.f;
			BaseMessage* msg = new BaseMessage();
			msg->insertShort(8);
			msg->insertInt(STRING_HASHCODE("CreateProjectileMessage"));
			msg->insertShort((uint16) ship.shipId);
			msg->insertByte((uint8) weapon);
			msg->insertByte(0);
			msg->insertByte((uint8) component);
			packShort(msg, ship.x, pos); packShort(msg, ship.z, pos); packShort(msg, ship.y, pos);
			packShort(msg, dx / dist * 7800.f, pos); packShort(msg, dz / dist * 7800.f, pos); packShort(msg, dy / dist * 7800.f, pos);
			msg->insertInt((uint32) (events.nowMs() + 1000));
			core.zone->getZoneClient()->sendMessage(msg);
			Thread::sleep(interval);
		}
		PlayObject now;
		bool still = events.position(target, now);
		myShip(ship);
		float ex = now.x - ship.x, ez = now.z - ship.z, ey = now.y - ship.y;
		JSONSerializationType extra;
		extra["distStart"] = startDist; extra["distEnd"] = still ? std::sqrt(ex * ex + ez * ez + ey * ey) : 0.f;
		extra["targetGone"] = gone;
		extra["targetMoves"] = events.moveCountOf(target) - movesStart;
		report(step, true, "fired " + std::to_string(shots) + " shot(s) with weapon " + std::to_string(weapon) + " at "
				+ std::to_string(target) + " " + events.nameOf(target) + " dist " + std::to_string((int) startDist) + "->"
				+ std::to_string((int) extra["distEnd"].get<float>()) + "m, target moved " + std::to_string(extra["targetMoves"].get<int>()) + "x"
				+ (gone ? ", target gone" : ""), extra);
	}

	void doWhere(const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		PlayObject me;
		if (!events.position(events.self, me)) {
			report(step, false, "own position unknown");
			return;
		}
		JSONSerializationType extra;
		extra["x"] = me.x; extra["y"] = me.y; extra["z"] = me.z; extra["planet"] = events.planet;
		if (me.parent) extra["cell"] = me.parent;
		if (me.container) extra["container"] = me.container;
		report(step, true, events.planet + " " + std::to_string((int) me.x) + " " + std::to_string((int) me.y), extra);
	}

	void doObjects(const JSONSerializationType& step) {
		PlayEvents& events = PlayEvents::instance();
		std::string name = s(step, "name");
		std::regex re(name.empty() ? std::string(".*") : name, std::regex::ECMAScript | std::regex::icase);
		auto found = events.nearby((float) num(step, "radius", 64), (uint32) num(step, "crc", 0),
				[&](const std::string& n) { return name.empty() || std::regex_search(n, re); });
		PlayObject me;
		events.position(events.self, me);
		JSONSerializationType list = JSONSerializationType::array();
		int max = (int) num(step, "max", 40);
		for (auto& o : found) {
			if ((int) list.size() >= max) break;
			list.push_back({{"oid", o.oid}, {"crc", o.crc}, {"name", o.name}, {"x", o.x}, {"y", o.y},
					{"dist", std::sqrt((o.x - me.x) * (o.x - me.x) + (o.y - me.y) * (o.y - me.y))}});
		}
		report(step, true, std::to_string(found.size()) + " object(s) nearby", {{"objects", list}});
	}

public:
	bool isOK() const override {
		return !skipped && result.isOK();
	}

	String getError() const override {
		return result.getError();
	}

	uint16 getErrorCode() const override {
		return result.getErrorCode();
	}

	void setSkipped() override {
		skipped = true;
	}

	JSONSerializationType toJSON() const override {
		JSONSerializationType json;
		json["action"] = getName();
		if (skipped) json["status"] = "skipped";
		else if (result.isOK()) json["status"] = "ok";
		else {
			json["status"] = "failed";
			json["error"] = result.getError().toCharArray();
			json["errorCode"] = result.getErrorCode();
		}
		json["passed"] = passed;
		json["failed"] = failed;
		json["steps"] = steps.size();
		return json;
	}

	String getHelpText() const override {
		return "--play <steps.json>  Play test steps in the world (see PlayAction.cpp); --play-stdin  read steps from stdin";
	}

	static ActionBase* factory() {
		return new PlayAction();
	}
};

static bool _registered_play =
	(ActionManager::registerAction("play", PlayAction::factory, PlayAction::fromArgs, PlayAction::fromJSON), true);
