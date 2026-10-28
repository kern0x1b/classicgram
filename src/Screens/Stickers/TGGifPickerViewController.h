#import <UIKit/UIKit.h>

@class TGGifEntry;

@interface TGGifPickerViewController : UIViewController

+ (void)purgeVideoStillCacheForAccountSwitch;

@property (nonatomic, copy) void (^onPicked)(TGGifEntry *gif);

@property (nonatomic, copy) void (^onPickFromLibrary)(void);

@end
