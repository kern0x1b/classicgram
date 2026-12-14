#import "TGVisiblePanels.h"

static NSHashTable *TGVisiblePanelSet(void) {
	static NSHashTable *panels = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		panels = [NSHashTable weakObjectsHashTable];
	});
	return panels;
}

void TGVisiblePanelRegister(id<TGVisiblePanel> panel) {
	[TGVisiblePanelSet() addObject:panel];
}

void TGVisiblePanelUnregister(id<TGVisiblePanel> panel) {
	[TGVisiblePanelSet() removeObject:panel];
}

void TGVisiblePanelsCloseAll(void) {
	for (id<TGVisiblePanel> panel in [TGVisiblePanelSet() allObjects])
		[panel closeWithoutAction];
}
