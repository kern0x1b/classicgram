#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableBadgeRowData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *badge;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL destructive;

+ (instancetype)dataWithTitle:(NSString *)title badge:(NSString *)badge detail:(NSString *)detail destructive:(BOOL)destructive;

@end
