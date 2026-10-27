#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTableStoryPreviewData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, strong) UIImage *preview;

+ (instancetype)dataWithPreview:(UIImage *)preview;

@end
