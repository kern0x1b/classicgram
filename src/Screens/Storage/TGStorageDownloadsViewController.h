#import "TGTableScreenController.h"

@interface TGStorageDownloadsViewController : TGTableScreenController <UIActionSheetDelegate>
@property (nonatomic, copy) void (^didChange)(void);
@end
