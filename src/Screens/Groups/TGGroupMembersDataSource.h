#import <UIKit/UIKit.h>
#import "TGGroupMembersScreen.h"

@class TGGroupMembersViewController;

@interface TGGroupMembersDataSource : NSObject <TGGroupMembersScreenSource>

@property (nonatomic, weak) TGGroupMembersViewController *controller;

- (void)startWithMode:(NSInteger)mode;

@end
