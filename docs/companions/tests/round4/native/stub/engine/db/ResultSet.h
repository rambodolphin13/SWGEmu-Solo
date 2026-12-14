// The engine3 interface (utils/engine3/MMOEngine/src/engine/db/ResultSet.h) without engine3's Object base.
#pragma once
#include "system/lang/Long.h"

namespace engine {
namespace db {
class ResultSet {
public:
	virtual ~ResultSet() {}
	virtual bool next() = 0;
	virtual bool getBoolean(int index) = 0;
	virtual int getInt(int index) = 0;
	virtual sys::uint32 getUnsignedInt(int index) = 0;
	virtual sys::int64 getLong(int index) = 0;
	virtual sys::uint64 getUnsignedLong(int index) = 0;
	virtual float getFloat(int index) = 0;
	virtual char* getString(int index) = 0;
	virtual sys::uint64 getRowsAffected() = 0;
	virtual sys::uint64 getLastAffectedRow() = 0;
	virtual sys::uint64 size() = 0;
};
}
}
