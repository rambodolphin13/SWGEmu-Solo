/*
 * DeadlockTestBase.cpp
 *
 *  Created on: 03/09/2013
 *      Author: victor
 */

#include "DeadlockTestBase.h"

#include "gtest/gtest.h"
#include "gmock/gmock.h"

#include "server/zone/objects/scene/SceneObject.h"

class LockMockSceneObject : public MockSceneObject {
	MOCK_LOCKS(LockMockSceneObject, MockSceneObject);
};


class DISABLED_GeneralDeadlockTestBase : public ::testing::Test {
public:
	Reference<LockMockSceneObject*> sceneObject1;
	Reference<LockMockSceneObject*> sceneObject2;
	Reference<LockMockSceneObject*> sceneObject3;
	Reference<LockMockSceneObject*> sceneObject4;

	Reference<LockMockSceneObject*> monitor;

	// Locker(ReadWriteLock*, ReadWriteLock*) bypasses the virtual lock(Lockable*)
	// hook in MOCK_LOCKS. Use the Lockable overload when exercising the detector.
	Lockable* crossTarget() const {
		return sceneObject1.get();
	}

	void checkCrossLock(LockMockSceneObject* other) {
		EXPECT_LOCKED(sceneObject1);
		EXPECT_LOCKED(other);
		EXPECT_TOTAL_LOCKED(2);
		auto* trace = Thread::getCurrentThread()->getLockableTrace();
		ASSERT_GT(trace->size(), 0);
		const auto& last = trace->get(trace->size() - 1);
		EXPECT_TRUE(last.locked);
		EXPECT_EQ(last.lockable, other);
		EXPECT_EQ(last.crossedTo, sceneObject1.get());
		EXPECT_FALSE(last.monitorLike);
	}

	DISABLED_GeneralDeadlockTestBase() {
		// Perform creation setup here.
	}

	~DISABLED_GeneralDeadlockTestBase() {
		// Clean up.
	}

	void SetUp() {
		// Perform setup of common constructs here.
		CLEAR_LOCK_TRACE();

		sceneObject1 = new LockMockSceneObject();
		sceneObject2 = new LockMockSceneObject();
		sceneObject3 = new LockMockSceneObject();
		sceneObject4 = new LockMockSceneObject();
		monitor = new LockMockSceneObject(true);
	}

	void TearDown() {
		// Perform clean up of common constructs here.
		CLEAR_LOCK_TRACE();

		sceneObject1 = nullptr;
		sceneObject2 = nullptr;
		sceneObject3 = nullptr;
		sceneObject4 = nullptr;
		monitor = nullptr;
	}
};

TEST_F(DISABLED_GeneralDeadlockTestBase, CrossLockTest) {
	EXPECT_TOTAL_LOCKED(0);

	Locker locker(sceneObject1);
	EXPECT_LOCKED(sceneObject1);
	EXPECT_TOTAL_LOCKED(1);
	EXPECT_THROW({ Locker locker2(sceneObject2); }, DeadlockException);
	EXPECT_UNLOCKED(sceneObject2);
}
/*
TEST_F(DISABLED_GeneralDeadlockTestBase, CrossLockToNullTest) {
	EXPECT_TOTAL_LOCKED(0);

	try {
		Locker locker2(sceneObject2, nullptr);

	} catch (DeadlockException& e) {
		SUCCEED();

		return;
	}

	FAIL() << "Cross lock to null lockable not detected!";
}

TEST_F(DISABLED_GeneralDeadlockTestBase, CrossLockToUnlockedTest) {
	EXPECT_TOTAL_LOCKED(0);

	try {
		Locker locker2(sceneObject2, sceneObject1);

	} catch (DeadlockException& e) {
		SUCCEED();

		return;
	}

	FAIL() << "Cross lock to non-locked lockable not detected!";
}
*/
TEST_F(DISABLED_GeneralDeadlockTestBase, ThreeLocksTest) {
	EXPECT_TOTAL_LOCKED(0);

	Locker locker(sceneObject1);
	Locker locker2(sceneObject2, crossTarget());
	checkCrossLock(sceneObject2);

	EXPECT_THROW({ Locker locker3(sceneObject3); }, DeadlockException);
	EXPECT_UNLOCKED(sceneObject3);
}

TEST_F(DISABLED_GeneralDeadlockTestBase, MonitorLockTest) {
	EXPECT_TOTAL_LOCKED(0);

	Locker locker(sceneObject1);

	Locker locker2(sceneObject2, crossTarget());
	checkCrossLock(sceneObject2);

	Locker locker3(monitor);
	EXPECT_LOCKED(monitor);

	EXPECT_TOTAL_LOCKED(3);
}

TEST_F(DISABLED_GeneralDeadlockTestBase, MultipleLocksTest) {
	EXPECT_TOTAL_LOCKED(0);

	Locker locker(sceneObject1);

	Locker locker2(sceneObject2, crossTarget());
	checkCrossLock(sceneObject2);

	Locker locker3(monitor);
	EXPECT_LOCKED(monitor);

	EXPECT_TOTAL_LOCKED(3);

	locker3.release();
	EXPECT_UNLOCKED(monitor);
	EXPECT_TOTAL_LOCKED(2);

	Locker locker4(monitor);
	EXPECT_LOCKED(monitor);

	EXPECT_TOTAL_LOCKED(3);

	locker4.release();
	EXPECT_UNLOCKED(monitor);
	EXPECT_TOTAL_LOCKED(2);

	locker2.release();
	EXPECT_UNLOCKED(sceneObject2);
	EXPECT_TOTAL_LOCKED(1);

	Locker locker5(monitor);
	EXPECT_LOCKED(monitor);

	EXPECT_TOTAL_LOCKED(2);

	locker5.release();
	EXPECT_UNLOCKED(monitor);
	EXPECT_TOTAL_LOCKED(1);

	Locker locker6(sceneObject3, crossTarget());
	checkCrossLock(sceneObject3);
}

void DeadlockDetector::detectDeadlock() {
	ArrayList<LockableTrace>* trace = Thread::getCurrentThread()->getLockableTrace();

	ArrayList<Lockable*> locked;

	for (int i = 0; i < trace->size(); ++i) {
		LockableTrace* lock = &trace->get(i);

		if (lock->locked) {
			Lockable* lastLockable = locked.size() > 0 ? locked.get(locked.size() - 1) : nullptr;
			LockableTrace* lastTrace = nullptr;
			// find last lock with lastLockable

			for (int j = i - 1; j >= 0 && !lastTrace; --j) {
				LockableTrace* lockTrace = &trace->get(j);

				if (lockTrace->lockable == lastLockable && lockTrace->locked) {
					lastTrace = lockTrace;

					break;
				}
			}

			if (lastLockable != nullptr) {
				if (lastTrace != nullptr && lastTrace->monitorLike)
					throw DeadlockException(lock->lockable, "Monitor trying to perform a lock!");

				//ASSERT_FALSE(lastTrace->monitorLike) << "Monitor trying to perform a lock!";

				if (locked.size() < 2 && !lock->monitorLike && !lock->crossedTo) {
					throw DeadlockException(lock->lockable, "Locking a second object without a crosslock!");
				}

				//ASSERT_FALSE(locked.size() < 2 && !lock->monitorLike && !lock->crossedTo) << "Locking a second object without a crosslock!";

				if (locked.size() >= 2 && !lock->monitorLike) {
					throw DeadlockException(lock->lockable, "Locking an object that is not a monitor while there are 2 objects already locked!");
				}

				//ASSERT_FALSE(locked.size() >= 2 && !lock->monitorLike) << "Locking an object that is not a monitor while there are 2 objects already locked!";
			}

			locked.add(lock->lockable);
		} else if (!lock->locked)
			locked.removeElement(lock->lockable);
	}
}

