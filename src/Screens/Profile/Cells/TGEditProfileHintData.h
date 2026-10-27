#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGEditProfileHintData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *text;
@property (nonatomic, strong) UIColor *colour;

+ (instancetype)dataWithText:(NSString *)text colour:(UIColor *)colour;

@end
