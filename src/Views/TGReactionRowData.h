#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGReactionRowData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *emoji;
@property (nonatomic, assign) int64_t senderId;
@property (nonatomic, strong) UIImage *photo;

@end
