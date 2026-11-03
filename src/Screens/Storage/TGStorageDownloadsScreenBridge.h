#import <Foundation/Foundation.h>
#import "TGStorageDownloadsBridge.h"

@class TGStorageDownloadEntry;

@interface TGStorageDownloadsScreenBridge : NSObject <TGStorageDownloadsBridge>

@property (nonatomic, strong, readonly) NSArray *entries;
@property (nonatomic, copy) dispatch_block_t onChange;
@property (nonatomic, copy) void (^onEntryTapped)(NSInteger index);
@property (nonatomic, copy) dispatch_block_t onClearTapped;

- (TGStorageDownloadEntry *)entryAtIndex:(NSInteger)index;
- (NSString *)titleForEntry:(TGStorageDownloadEntry *)entry;
- (void)reloadSoon;

@end
