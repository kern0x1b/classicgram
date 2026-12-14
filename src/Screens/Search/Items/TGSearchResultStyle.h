#import <UIKit/UIKit.h>
#import "TGSearchResultItem.h"

@protocol TGSearchResultStyle <NSObject>

- (NSString *)reuseIdentifierForKind:(TGSearchRowKind)kind;
- (Class)cellClassForKind:(TGSearchRowKind)kind;
- (UIImage *)avatarWithInitials:(NSString *)initials size:(CGFloat)size colourId:(int64_t)colourId;

@end
