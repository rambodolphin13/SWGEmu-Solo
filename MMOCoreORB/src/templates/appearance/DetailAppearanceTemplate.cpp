
/*
 * DetailAppearanceTemplate.cpp
 *
 *  Created on: 10/12/2010
 *      Author: victor
 */

#include "DetailAppearanceTemplate.h"
#include "templates/manager/TemplateManager.h"

void DetailAppearanceTemplate::parse(IffStream* iffStream) {
	iffStream->openForm('DTLA');

	uint32 version = iffStream->getNextFormType();
	iffStream->openForm(version);

	AppearanceTemplate::readObject(iffStream);

	//if (iffStream->getNextFormType() == 'PIVT') {

	if (version != '0005') {
		iffStream->openChunk('PIVT');
		iffStream->closeChunk('PIVT');
	}
	//}

	Chunk* infoChunk = iffStream->openChunk('INFO');
	
	iffStream->closeChunk('INFO');

	Chunk* dataChunk = iffStream->openForm('DATA');

	int subChunks = dataChunk->getChunksSize();

	//loading last child only
	for (int i = 0; i < subChunks; ++i) {
		iffStream->openChunk('CHLD');

		int var1 = iffStream->getInt();

		String meshFile;
		iffStream->getString(meshFile);

		if (i == subChunks - 1) {
			// Solo: CU/NGE LODs name their children with the full path (appearance/mesh/...), older ones without
			const String meshPath = meshFile.beginsWith("appearance/") ? meshFile : "appearance/" + meshFile;
			AppearanceTemplate* templ = TemplateManager::instance()->getAppearanceTemplate(meshPath);
			firstMesh = templ;

			if (templ == nullptr)
				TemplateManager::instance()->error() << "detail appearance " << getFileName() << ": no usable mesh in " << meshPath << " (no collision)";
		}

		iffStream->closeChunk('CHLD');
	}

	iffStream->closeForm('DATA');

	iffStream->closeForm(version);
	iffStream->closeForm('DTLA');
}
