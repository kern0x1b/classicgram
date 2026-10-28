#import <UIKit/UIKit.h>

@class TDSticker;

@interface TGBusinessStartPageStickerPickerViewController : UIViewController

@property (nonatomic, copy) void (^onPicked)(TDSticker *sticker);

@end
