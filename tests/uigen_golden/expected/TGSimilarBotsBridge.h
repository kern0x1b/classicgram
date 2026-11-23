#import <Foundation/Foundation.h>
#import "TGSimilarBotsContent.h"

@protocol TGSimilarBotsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGSimilarBotsBridge <NSObject>

- (TGSimilarBotsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)countText;

@end
