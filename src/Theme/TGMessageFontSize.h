#import <Foundation/Foundation.h>

@interface TGMessageFontSize : NSObject

+ (NSArray *)sizes;
+ (CGFloat)defaultSize;
+ (CGFloat)storedSize;
+ (void)setSize:(CGFloat)size;

@end
