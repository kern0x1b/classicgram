#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableCallSummaryData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *status;
@property (nonatomic, readonly, assign) BOOL live;

+ (instancetype)dataWithTitle:(NSString *)title status:(NSString *)status live:(BOOL)live;

@end
