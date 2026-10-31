#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGDecodeFaultLog : NSObject

- (instancetype)initWithPath:(NSString *)path;
- (void)appendLine:(NSString *)line;
- (NSString *)contents;

@end

NS_ASSUME_NONNULL_END
