#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGColourSwatchRowData : NSObject

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) NSInteger rgb;
@property (nonatomic, readonly, assign) BOOL chosen;

+ (instancetype)dataWithTitle:(NSString *)title rgb:(NSInteger)rgb chosen:(BOOL)chosen;

@end

@interface TGColourSwatchRowData (TGTableSlot) <TGTableSlotData>

@end
