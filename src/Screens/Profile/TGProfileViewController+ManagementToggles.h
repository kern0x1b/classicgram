#import <UIKit/UIKit.h>

@interface TGProfileViewController (ManagementToggles)

- (void)toggleSignatures:(BOOL)authorsRow;
- (void)setHistoryAvailableTo:(BOOL)available;
- (void)toggleHiddenMembers;
- (void)toggleAntiSpam;
- (void)toggleProtectedContent;
- (void)toggleAutomaticTranslation;

@end
