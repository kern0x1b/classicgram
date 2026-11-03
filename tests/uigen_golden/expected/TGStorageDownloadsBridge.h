#import <Foundation/Foundation.h>
#import "TGStorageDownloadsContent.h"

@protocol TGStorageDownloadsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *rowId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGStorageDownloadsBridge <NSObject>

- (TGStorageDownloadsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)loadMoreDownloads;
- (void)pauseAllTapped;
- (void)retryPressed;
- (void)selectItem:(id<TGStorageDownloadsItem>)item;

@end
