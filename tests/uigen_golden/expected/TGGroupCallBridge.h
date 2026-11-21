#import <Foundation/Foundation.h>
#import "TGGroupCallContent.h"

@protocol TGGroupCallItem <NSObject>

@property (nonatomic, readonly, strong) id image;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, assign) long long senderId;
@property (nonatomic, readonly, copy) NSString *subtitle;

@end

@protocol TGGroupCallBridge <NSObject>

- (TGGroupCallContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)callTitle;
- (NSString *)callStatus;
- (BOOL)callIsLive;
- (NSString *)speakersFooter;

@end
