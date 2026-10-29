#import <Foundation/Foundation.h>

@class TDChat;

NSArray *TGChatSwipeActionKinds(TDChat *chat,
	BOOL muted,
	BOOL showingSearchResults,
	BOOL multiSelecting,
	BOOL showingArchive);
