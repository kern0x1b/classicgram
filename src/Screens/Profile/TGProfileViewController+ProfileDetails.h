#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@class TDUser;
@class TDUserFullInfo;

@interface TGProfileViewController (ProfileDetails)

- (void)loadDetails;

- (void)loadGroupDetailRows;

- (void)loadUserDetailRows;

- (void)appendPhoneRowTo:(NSMutableArray *)rows fromUser:(TDUser *)user;

- (void)applyFallbackNameFromUser;

- (void)appendUsernameRowTo:(NSMutableArray *)rows fromUser:(TDUser *)user;

- (void)loadFullUserProfile;

- (void)applyFullUserProfile:(TDUserFullInfo *)info;

- (NSString *)businessHoursText;

- (void)rebuildDetailRows;

- (void)loadContactFlags;

- (void)loadMedia;

@end
