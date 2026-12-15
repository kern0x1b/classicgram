#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@interface TGWebMStickerDecoder : NSObject

- (instancetype)initWithPath:(NSString *)path;

@property (nonatomic, readonly) NSTimeInterval frameDuration;

- (CGImageRef)copyNextFrameFittingSide:(NSUInteger)side CF_RETURNS_RETAINED;
- (void)rewind;

@end
