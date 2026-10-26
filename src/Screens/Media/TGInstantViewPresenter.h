#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@class TGInstantViewItem;

@interface TGInstantViewPresenter : NSObject

- (TGInstantViewItem *)itemAtRow:(NSInteger)row;
- (void)updateWithBlocks:(NSArray *)blocks width:(CGFloat)width;

@end
