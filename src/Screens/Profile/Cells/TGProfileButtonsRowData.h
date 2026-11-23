#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGProfileButtonsRowData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *leftKey;
@property (nonatomic, copy) NSString *leftTitle;
@property (nonatomic, assign) BOOL leftEnabled;
@property (nonatomic, copy) NSString *rightKey;
@property (nonatomic, copy) NSString *rightTitle;
@property (nonatomic, assign) BOOL rightEnabled;
@property (nonatomic, copy) void (^tapped)(NSString *key, UIView *anchor);

+ (instancetype)dataWithData:(id)data;

@end
