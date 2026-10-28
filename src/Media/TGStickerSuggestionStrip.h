#import <UIKit/UIKit.h>

@class TDSticker;

@interface TGStickerSuggestionStrip : UIView

@property (nonatomic, copy) void (^onStickerPicked)(TDSticker *sticker);

@property (nonatomic, copy) void (^onVisibilityChanged)(BOOL visible);

+ (CGFloat)preferredHeight;

- (void)updateForText:(NSString *)text;

- (void)clear;

@end
