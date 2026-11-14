#import <UIKit/UIKit.h>

@class TDAnimation;
@class TDInlineQueryResultAnimation;

@interface TGGifPickerViewController : UIViewController

+ (void)purgeVideoStillCacheForAccountSwitch;

@property (nonatomic, copy) void (^onPicked)(TDAnimation *animation, TDInlineQueryResultAnimation *_Nullable inlineResult, int64_t inlineQueryId);

@property (nonatomic, copy) void (^onPickFromLibrary)(void);

@end
