#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGContactBannerData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *title;

+ (instancetype)dataWithTitle:(NSString *)title;

@end
