#include "gtest/gtest.h"
#include "server/zone/objects/scene/SceneObject.h"
#include "server/zone/objects/scene/LuaSceneObject.h"
#include <memory>

// SWG-103. Check the actual Lua entry points with the server's X, Z, Y order.
// Unequal coordinates also catch a vertical/horizontal argument swap.
TEST(LuaSceneObjectTest, AltitudeInPositionDistance) {
	Reference<SceneObject*> scene = new SceneObject();
	Locker locker(scene);
	scene->initializePosition(125, -50, 91);

	std::unique_ptr<lua_State, decltype(&lua_close)> state(luaL_newstate(), lua_close);
	auto* L = state.get();
	ASSERT_NE(nullptr, L);
	lua_pushlightuserdata(L, scene.get());
	LuaSceneObject object(L);

	auto point = [L](float x, float z, float y) {
		lua_settop(L, 0);
		lua_pushnumber(L, x);
		lua_pushnumber(L, z);
		lua_pushnumber(L, y);
	};

	point(125, 250, 91);
	ASSERT_EQ(1, object.getDistanceToPosition3d(L));
	EXPECT_FLOAT_EQ(300.f, lua_tonumber(L, -1));

	point(425, -450, 91);
	ASSERT_EQ(1, object.getDistanceToPosition3d(L));
	EXPECT_FLOAT_EQ(500.f, lua_tonumber(L, -1));

	point(185, 250, 11);
	ASSERT_EQ(1, object.getDistanceToPosition(L));
	EXPECT_FLOAT_EQ(100.f, lua_tonumber(L, -1));
}
