#import <UIKit/UIKit.h>
#import "TGStorageScreen.h"

@class TGTableScreenController;

@interface TGStorageDataSource : NSObject <TGStorageScreenSource, UIActionSheetDelegate>

@property (nonatomic, weak) TGTableScreenController *controller;

- (void)reload;
- (void)appear;

@end
