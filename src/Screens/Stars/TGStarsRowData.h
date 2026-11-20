#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

typedef NS_ENUM(NSInteger, TGStarsRowStyle) {
	TGStarsRowStyleItem,
	TGStarsRowStyleBalance,
	TGStarsRowStyleStatus,
	TGStarsRowStyleAction
};

@interface TGStarsRowData : NSObject <TGTableSlotData>

+ (instancetype)dataWithSlot:(TGStarsRowData *)slot;

@property (nonatomic, assign) TGStarsRowStyle style;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) UIColor *titleColour;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, strong) UIColor *detailColour;
@property (nonatomic, strong) UIImage *avatar;
@property (nonatomic, copy) NSString *accessoryText;
@property (nonatomic, strong) UIColor *accessoryColour;
@property (nonatomic, assign) BOOL selectable;

@end
