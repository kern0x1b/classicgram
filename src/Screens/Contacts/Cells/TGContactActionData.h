#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGContactActionData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *iconName;
@property (nonatomic, assign) CGPoint iconOrigin;

+ (instancetype)dataWithTitle:(NSString *)title iconName:(NSString *)iconName iconOrigin:(CGPoint)iconOrigin;

@end
