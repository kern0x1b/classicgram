#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTableProfileHeaderData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *status;
@property (nonatomic, readonly, strong) UIImage *avatar;

+ (instancetype)dataWithName:(NSString *)name status:(NSString *)status avatar:(UIImage *)avatar;

@end
