#import <UIKit/UIKit.h>
#import "TGStorageDownloadsController.h"

@interface TGStorageDownloadsViewController : TGStorageDownloadsController <UIActionSheetDelegate>
@property (nonatomic, copy) void (^didChange)(void);
@end
