#import "TGTableScreenController.h"
#import "TGAutoDownloadBridge.h"

@interface TGAutoDownloadController : TGTableScreenController

@property (nonatomic, weak) id<TGAutoDownloadBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGAutoDownloadBridge>)bridge;

@end
