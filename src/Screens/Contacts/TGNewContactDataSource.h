#import <UIKit/UIKit.h>
#import "TGNewContactScreen.h"

@class TGNewContactViewController;
@class TGNewContactHeaderView;

@interface TGNewContactDataSource : NSObject <TGNewContactScreenSource, UIActionSheetDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>

@property (nonatomic, weak) TGNewContactViewController *controller;
@property (nonatomic, weak) TGNewContactHeaderView *headerView;

- (void)reload;
- (void)formDidChange;
- (void)addPhotoPressed;

@end
