#import <Foundation/Foundation.h>
#import "TGPaidReactorsContent.h"

@protocol TGPaidReactorsItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, assign) BOOL isChat;
@property (nonatomic, readonly, assign) BOOL isOther;
@property (nonatomic, readonly, assign) BOOL isUser;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGPaidReactorsBridge <NSObject>

- (TGPaidReactorsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)reactorsTitle;
- (void)close;

@end
