#import <UIKit/UIKit.h>
#import "TGTableSlot.h"
#import "TGProfileAction.h"

@interface TGProfileButtonsRowData : NSObject <TGTableSlotData>

@property (nonatomic, assign) TGProfileAction leftAction;
@property (nonatomic, copy) NSString *leftTitle;
@property (nonatomic, assign) BOOL leftEnabled;
@property (nonatomic, assign) TGProfileAction rightAction;
@property (nonatomic, copy) NSString *rightTitle;
@property (nonatomic, assign) BOOL rightEnabled;
@property (nonatomic, copy) void (^tapped)(TGProfileAction action, UIView *anchor);

+ (instancetype)dataWithData:(id)data;

@end
