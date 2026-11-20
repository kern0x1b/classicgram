#import "TGTableScreenController.h"
#import "TGAutoDownloadKindBridge.h"

@interface TGAutoDownloadKindController : TGTableScreenController

@property (nonatomic, weak) id<TGAutoDownloadKindBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGAutoDownloadKindBridge>)bridge;

@end
