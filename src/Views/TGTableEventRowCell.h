#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTableEventRowCell : UITableViewCell <TGTableSlotCell>

+ (CGFloat)heightForText:(NSString *)text width:(CGFloat)width;

@end
