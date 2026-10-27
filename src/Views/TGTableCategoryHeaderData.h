#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableCategoryHeaderData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL first;

@end
