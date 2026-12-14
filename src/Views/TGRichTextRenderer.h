#import <UIKit/UIKit.h>
#import "TGRichTextLayout.h"

@interface TGRichTextRenderer : NSObject

+ (instancetype)rendererWithLayout:(TGRichTextLayout *)layout;

@property (nonatomic, readonly) TGRichTextLayout *layout;

- (void)drawInRect:(CGRect)rect;

- (NSDictionary *)linkAtPoint:(CGPoint)point inRect:(CGRect)rect;

- (NSUInteger)stringIndexAtPoint:(CGPoint)point inRect:(CGRect)rect;

- (NSArray *)rectsForRange:(NSRange)range inRect:(CGRect)rect;

- (BOOL)spoilerAtPoint:(CGPoint)point inRect:(CGRect)rect;

- (NSNumber *)collapsibleBlockAtPoint:(CGPoint)point inRect:(CGRect)rect;

@end
