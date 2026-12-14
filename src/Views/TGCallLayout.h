#import <UIKit/UIKit.h>

@interface TGCallLayout : NSObject

+ (instancetype)layoutForBounds:(CGRect)bounds retinaPixel:(CGFloat)retinaPixel;

@property (nonatomic, readonly) CGFloat avatarSide;
@property (nonatomic, readonly) CGRect avatarFrame;
@property (nonatomic, readonly) CGRect nameFrame;
@property (nonatomic, readonly) CGRect statusFrame;
@property (nonatomic, readonly) CGRect emojiKeyFrame;
@property (nonatomic, readonly) CGRect videoNoticeFrame;
@property (nonatomic, readonly) CGRect localPreviewFrame;

@property (nonatomic, readonly) CGRect leftFrame;
@property (nonatomic, readonly) CGRect rightFrame;
@property (nonatomic, readonly) CGRect speakerFrame;
@property (nonatomic, readonly) CGRect videoRowFrame;
@property (nonatomic, readonly) CGRect videoToggleFrame;
@property (nonatomic, readonly) CGRect cameraSwitchFrame;

@property (nonatomic, readonly) CGRect ratingNameFrame;
@property (nonatomic, readonly) CGRect ratingStatusFrame;
@property (nonatomic, readonly) CGRect ratingPanelFrame;

@property (nonatomic, readonly) CGFloat keyboardHeight;

@end
