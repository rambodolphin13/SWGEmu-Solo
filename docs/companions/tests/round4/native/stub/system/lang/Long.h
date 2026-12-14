// Type stand-ins so server/db/ResultSet.h compiles without engine3. Row parsing only;
// the counters under test come from libmariadb, not from here.
#pragma once
#include <cstdint>
#include <cstdlib>

namespace sys {
typedef uint32_t uint32;
typedef int64_t int64;
typedef uint64_t uint64;
}

struct Long {
	static sys::int64 valueOf(const char* s) { return strtoll(s, nullptr, 10); }
	static sys::uint64 unsignedvalueOf(const char* s) { return strtoull(s, nullptr, 10); }
};
