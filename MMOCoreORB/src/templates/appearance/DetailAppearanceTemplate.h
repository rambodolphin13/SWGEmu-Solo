/*
 * DetailAppearanceTemplate.h
 *
 *  Created on: 10/12/2010
 *      Author: victor
 */

#ifndef DETAILAPPEARANCETEMPLATE_H_
#define DETAILAPPEARANCETEMPLATE_H_

#include "templates/appearance/AppearanceTemplate.h"

class DetailAppearanceTemplate : public AppearanceTemplate {
	const AppearanceTemplate* firstMesh;
public:
	virtual uint32 getType() const {
		return 'DTAL';
	}

	DetailAppearanceTemplate() {
		firstMesh = nullptr;
	}

	~DetailAppearanceTemplate() {
	}

	void readObject(IffStream* templateData) {
		parse(templateData);
	}

	void parse(IffStream* iffStream);

	virtual bool testCollide(const Sphere& testsphere) const {
		// Solo: a LOD whose last child is a type the server cannot read (an NGE file) has no mesh: no collision
		return firstMesh != nullptr && firstMesh->testCollide(testsphere);
	}

	/**
	 * Checks for intersection against ray, stops on any intersection
	 * @return intersectionDistance, triangle which it intersects
	 */
	virtual bool intersects(const Ray& ray, float distance, float& intersectionDistance, Triangle*& triangle, bool checkPrimitives = false) const {
		return firstMesh != nullptr && firstMesh->intersects(ray, distance, intersectionDistance, triangle, checkPrimitives);
	}

	/**
	 * Checks for all intersections
	 */
	virtual int intersects(const Ray& ray, float maxDistance, SortedVector<IntersectionResult>& result) const {
		return firstMesh != nullptr ? firstMesh->intersects(ray, maxDistance, result) : 0;
	}

	virtual Vector<Reference<MeshData* > > getTransformedMeshData(const Matrix4& parentTransform) const {
		Vector<Reference<MeshData* > > meshes;
		if(firstMesh != nullptr)
			meshes.addAll(firstMesh->getTransformedMeshData(parentTransform));
		return meshes;
	}

};

#endif /* DETAILAPPEARANCETEMPLATE_H_ */
