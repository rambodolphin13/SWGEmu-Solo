#ifndef REACTORPUMP_H_
#define REACTORPUMP_H_

namespace ReactorPump {
	// Balance defaults. The command table gives the effect but no numeric tuning.
	constexpr char TaskName[] = "pilotPumpReactor";
	constexpr int DurationMs = 15000;
	constexpr int CooldownMs = 60000;
	constexpr float Multiplier = 1.20f;
}

#endif
