#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableCategoryHeaderData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL first;
@property (nonatomic, assign) BOOL quiet;
@property (nonatomic, copy) NSString *actionTitle;
@property (nonatomic, copy) dispatch_block_t actionBlock;

+ (instancetype)dataWithTitle:(NSString *)title first:(BOOL)first quiet:(BOOL)quiet;

@end
