#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTableMessageRowData : NSObject <TGTableSlotData>

@property (nonatomic, strong) UIImage *image;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *text;

+ (instancetype)dataWithRow:(TGTableMessageRowData *)row;
+ (instancetype)dataWithTitle:(NSString *)title text:(NSString *)text;

@end
