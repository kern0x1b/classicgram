#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGContactDividerData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL first;

+ (instancetype)dataWithTitle:(NSString *)title first:(BOOL)first;

@end
