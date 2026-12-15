#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@interface TGProfileViewController (SettingsUpdates)

- (void)applyUnrestrictBoostPresetAtIndex:(NSInteger)index;

- (void)applyChannelMainProfileTabAtIndex:(NSInteger)index;

- (void)upgradeToSupergroup;

- (void)applyUpgradedChatId:(int64_t)newChatId;

- (void)convertToBroadcastGroup;

- (void)setStickerSetNamed:(NSString *)name;

- (void)saveChatDescription:(NSString *)description;

@end
