#import <Foundation/Foundation.h>
#import "TGSeenByContent.h"

@protocol TGSeenByItem <NSObject>

@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGSeenByBridge <NSObject>

- (TGSeenByContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)statusText;

@end
