#import <Foundation/Foundation.h>

@interface TGStorySettingsContent : NSObject

@property (nonatomic, copy) NSString *closeFriendsText;
@property (nonatomic, copy) NSString *exceptionCountText;
@property (nonatomic, copy) NSString *hiddenCountText;
@property (nonatomic, assign) BOOL preloadOnMobile;
@property (nonatomic, assign) BOOL preloadOnWifi;
@property (nonatomic, copy) NSString *reactionSourceTitle;

@end
