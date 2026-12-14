#import "TGChatPositions.h"
#import "TDLib.h"

static TDChatPosition *TGPositionInList(NSArray *positions, NSString *listType) {
	if (![positions isKindOfClass:[NSArray class]])
		return nil;
	for (id entry in positions) {
		if (![entry isKindOfClass:TDChatPosition.class])
			continue;
		TDChatPosition *position = entry;
		if ([position.list.typeName isEqualToString:listType])
			return position;
	}
	return nil;
}

int64_t TGOrderInList(NSArray *positions, NSString *listType) {
	return TGPositionInList(positions, listType).order;
}

int64_t TGMainListOrder(NSArray *positions) {
	return TGOrderInList(positions, @"chatListMain");
}

int64_t TGArchiveOrder(NSArray *positions) {
	return TGOrderInList(positions, @"chatListArchive");
}

BOOL TGPinnedInMain(NSArray *positions) {
	return TGPositionInList(positions, @"chatListMain").isPinned;
}

BOOL TGPinnedInArchive(NSArray *positions) {
	return TGPositionInList(positions, @"chatListArchive").isPinned;
}
