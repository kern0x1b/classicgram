#import <Foundation/Foundation.h>
#import "TDFileType.h"

@class TDStorageStatistics;
@class TDStorageStatisticsByChat;

NSString *TGStorageFileTypeName(TDFileTypeKind kind);
NSDictionary *TGStorageSizesByFileTypeAcrossChats(NSArray *chats);
NSArray *TGStorageLargestChats(NSArray *chats, NSInteger limit);
TDStorageStatisticsByChat *TGStorageChatUsage(TDStorageStatistics *statistics, int64_t chatId);
long long TGStorageChatUsageBytes(TDStorageStatistics *statistics, int64_t chatId);
NSInteger TGStorageChatUsageFiles(TDStorageStatistics *statistics, int64_t chatId);
