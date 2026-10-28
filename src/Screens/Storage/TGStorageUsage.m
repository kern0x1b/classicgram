#import "TGStorageUsage.h"
#import "TDStorageStatistics.h"
#import "TDStorageStatisticsByChat.h"
#import "TDStorageStatisticsByFileType.h"

NSDictionary *TGStorageSizesByFileTypeAcrossChats(NSArray *chats) {
	NSMutableDictionary *sizes = [NSMutableDictionary dictionary];
	for (TDStorageStatisticsByChat *chat in chats) {
		for (TDStorageStatisticsByFileType *byType in chat.byFileType) {
			TDFileTypeKind kind = byType.fileType ? byType.fileType.kind : TDFileTypeKindUnknown;
			NSNumber *key = @(kind);
			NSDictionary *have = sizes[key];
			sizes[key] = @{@"size" : @([have[@"size"] longLongValue] + byType.size),
				@"count" : @([have[@"count"] integerValue] + byType.count)};
		}
	}
	return sizes;
}

NSArray *TGStorageLargestChats(NSArray *chats, NSInteger limit) {
	NSArray *sorted = [chats sortedArrayUsingComparator:^NSComparisonResult(TDStorageStatisticsByChat *a, TDStorageStatisticsByChat *b) {
		if (a.size == b.size)
			return NSOrderedSame;
		return a.size > b.size ? NSOrderedAscending : NSOrderedDescending;
	}];
	NSMutableArray *largest = [NSMutableArray array];
	for (TDStorageStatisticsByChat *chat in sorted) {
		if (chat.size <= 0)
			continue;
		[largest addObject:chat];
		if ((NSInteger)largest.count >= limit)
			break;
	}
	return largest;
}

TDStorageStatisticsByChat *TGStorageChatUsage(TDStorageStatistics *statistics, int64_t chatId) {
	for (TDStorageStatisticsByChat *chat in statistics.byChat) {
		if (chat.chatId == chatId)
			return chat;
	}
	return nil;
}

long long TGStorageChatUsageBytes(TDStorageStatistics *statistics, int64_t chatId) {
	TDStorageStatisticsByChat *usage = TGStorageChatUsage(statistics, chatId);
	return usage ? usage.size : 0;
}

NSInteger TGStorageChatUsageFiles(TDStorageStatistics *statistics, int64_t chatId) {
	TDStorageStatisticsByChat *usage = TGStorageChatUsage(statistics, chatId);
	return usage ? usage.count : 0;
}
