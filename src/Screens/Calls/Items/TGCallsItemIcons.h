#import <UIKit/UIKit.h>

@protocol TGCallsItemIcons <NSObject>

- (UIColor *)missedColour;
- (UIImage *)arrowImageForOutgoing:(BOOL)outgoing missed:(BOOL)missed;
- (UIImage *)avatarWithInitials:(NSString *)initials size:(CGFloat)size colourId:(int64_t)colourId;

@end
