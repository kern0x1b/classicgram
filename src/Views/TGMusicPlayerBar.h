#import <UIKit/UIKit.h>

@interface TGMusicPlayerBar : UIView

+ (void)startObservingPlayback;
+ (void)reanchor;

+ (void)setHostProvider:(UIView * (^)(void))provider;
+ (void)setFullPlayerPresenter:(void (^)(void))presenter;

+ (CGFloat)barHeight;

- (void)openFullPlayer;

@end
