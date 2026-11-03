#import "TGTableScreenController.h"
#import "TGStorageDownloadsBridge.h"

@interface TGStorageDownloadsController : TGTableScreenController

@property (nonatomic, weak) id<TGStorageDownloadsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStorageDownloadsBridge>)bridge;

@end
