#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

// The explanation above the phone step's group: a centred, multi-line line of text.
@interface TGLoginNoticeData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *text;

+ (instancetype)dataWithText:(NSString *)text;

@end
