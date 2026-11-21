#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableEventRowData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *body;
@property (nonatomic, copy) NSString *date;
@property (nonatomic, copy) NSString *initials;
@property (nonatomic, assign) int64_t colourId;
@property (nonatomic, assign) BOOL selectable;

+ (instancetype)dataWithTitle:(NSString *)title body:(NSString *)body date:(NSString *)date initials:(NSString *)initials colourId:(int64_t)colourId selectable:(BOOL)selectable;

@end
