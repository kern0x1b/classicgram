#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@class TDPageBlock;
@class TGInstantViewItem;

@interface TGInstantViewBlockData : NSObject <TGTableSlotData>

@property (nonatomic, strong, readonly) TGInstantViewItem *view;
@property (nonatomic, strong, readonly) UIImage *photo;
@property (nonatomic, strong, readonly) TDPageBlock *source;
@property (nonatomic, copy, readonly) void (^linkAction)(NSDictionary *link);

+ (instancetype)dataWithView:(TGInstantViewItem *)view
					   photo:(UIImage *)photo
					  source:(TDPageBlock *)source
				  linkAction:(void (^)(NSDictionary *link))linkAction;

@end
