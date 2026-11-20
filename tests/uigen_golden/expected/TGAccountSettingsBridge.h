#import <Foundation/Foundation.h>
#import "TGAccountSettingsContent.h"

@protocol TGAccountSettingsBridge <NSObject>

- (TGAccountSettingsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)birthdayTapped;
- (void)colourTapped;
- (void)emojiStatusTapped;
- (void)loginEmailTapped;
- (void)nameTapped;
- (void)personalChannelTapped;
- (void)phoneTapped;
- (void)photosTapped;
- (void)profileMusicTapped;
- (void)publicLinkTapped;
- (void)usernameTapped;
- (void)verifyEmailTapped;

@end
