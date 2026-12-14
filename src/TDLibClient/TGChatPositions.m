#import "TGChatPositions.h"
#import "TDLib.h"

static TDChatPosition *TGPositionInList(NSArray *positions, Class listClass) {
	if (![positions isKindOfClass:[NSArray class]])
		return nil;
	for (id entry in positions) {
		if (![entry isKindOfClass:TDChatPosition.class])
			continue;
		TDChatPosition *position = entry;
		if ([position.list isKindOfClass:listClass])
			return position;
	}
	return nil;
}

int64_t TGOrderInList(NSArray *positions, Class listClass) {
	return TGPositionInList(positions, listClass).order;
}

int64_t TGMainListOrder(NSArray *positions) {
	return TGOrderInList(positions, TDChatListMain.class);
}

int64_t TGArchiveOrder(NSArray *positions) {
	return TGOrderInList(positions, TDChatListArchive.class);
}

BOOL TGPinnedInMain(NSArray *positions) {
	return TGPositionInList(positions, TDChatListMain.class).isPinned;
}

BOOL TGPinnedInArchive(NSArray *positions) {
	return TGPositionInList(positions, TDChatListArchive.class).isPinned;
}
