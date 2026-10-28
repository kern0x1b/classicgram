#import "TGStorageUsage.h"
#import "TDStorageStatistics.h"
#import "TDStorageStatisticsByChat.h"
#import "TDStorageStatisticsByFileType.h"

NSString *TGStorageFileTypeName(TDFileTypeKind kind) {
	switch (kind) {
		case TDFileTypeKindFileTypeAnimation: return @"fileTypeAnimation";
		case TDFileTypeKindFileTypeAudio: return @"fileTypeAudio";
		case TDFileTypeKindFileTypeDocument: return @"fileTypeDocument";
		case TDFileTypeKindFileTypeLivePhotoVideo: return @"fileTypeLivePhotoVideo";
		case TDFileTypeKindFileTypeNone: return @"fileTypeNone";
		case TDFileTypeKindFileTypeNotificationSound: return @"fileTypeNotificationSound";
		case TDFileTypeKindFileTypePhoto: return @"fileTypePhoto";
		case TDFileTypeKindFileTypePhotoStory: return @"fileTypePhotoStory";
		case TDFileTypeKindFileTypeProfilePhoto: return @"fileTypeProfilePhoto";
		case TDFileTypeKindFileTypeSecret: return @"fileTypeSecret";
		case TDFileTypeKindFileTypeSecretThumbnail: return @"fileTypeSecretThumbnail";
		case TDFileTypeKindFileTypeSecure: return @"fileTypeSecure";
		case TDFileTypeKindFileTypeSelfDestructingLivePhotoVideo: return @"fileTypeSelfDestructingLivePhotoVideo";
		case TDFileTypeKindFileTypeSelfDestructingPhoto: return @"fileTypeSelfDestructingPhoto";
		case TDFileTypeKindFileTypeSelfDestructingVideo: return @"fileTypeSelfDestructingVideo";
		case TDFileTypeKindFileTypeSelfDestructingVideoNote: return @"fileTypeSelfDestructingVideoNote";
		case TDFileTypeKindFileTypeSelfDestructingVoiceNote: return @"fileTypeSelfDestructingVoiceNote";
		case TDFileTypeKindFileTypeSticker: return @"fileTypeSticker";
		case TDFileTypeKindFileTypeThumbnail: return @"fileTypeThumbnail";
		case TDFileTypeKindFileTypeVideo: return @"fileTypeVideo";
		case TDFileTypeKindFileTypeVideoNote: return @"fileTypeVideoNote";
		case TDFileTypeKindFileTypeVideoStory: return @"fileTypeVideoStory";
		case TDFileTypeKindFileTypeVoiceNote: return @"fileTypeVoiceNote";
		case TDFileTypeKindFileTypeWallpaper: return @"fileTypeWallpaper";
		case TDFileTypeKindFileTypeUnknown:
		case TDFileTypeKindUnknown:
			return @"fileTypeUnknown";
	}
	return @"fileTypeUnknown";
}

NSDictionary *TGStorageSizesByFileTypeAcrossChats(NSArray *chats) {
	NSMutableDictionary *sizes = [NSMutableDictionary dictionary];
	for (TDStorageStatisticsByChat *chat in chats) {
		for (TDStorageStatisticsByFileType *byType in chat.byFileType) {
			TDFileTypeKind kind = byType.fileType ? byType.fileType.kind : TDFileTypeKindUnknown;
			NSString *name = TGStorageFileTypeName(kind);
			NSDictionary *have = sizes[name];
			sizes[name] = @{@"size" : @([have[@"size"] longLongValue] + byType.size),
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
