#import <Foundation/Foundation.h>
#import "TGDirectMessagesSettingsScreen.h"

@class TGDirectMessagesSettingsViewController;

@interface TGDirectMessagesSettingsDataSource : NSObject <TGDirectMessagesSettingsScreenSource>

@property (nonatomic, weak) TGDirectMessagesSettingsViewController *controller;

- (void)loadCommission;

@end
