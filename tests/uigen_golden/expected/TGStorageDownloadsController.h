#import "TGTableScreenController.h"
#import "TGStorageDownloadsBridge.h"

@interface TGStorageDownloadsController : TGTableScreenController

- (instancetype)initWithBridge:(id<TGStorageDownloadsBridge>)bridge;

@end
