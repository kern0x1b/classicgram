#import <Foundation/Foundation.h>
#import "TGCallDetailContent.h"

@protocol TGCallDetailItem <NSObject>

@property (nonatomic, readonly, assign) BOOL answered;
@property (nonatomic, readonly, strong) id arrow;
@property (nonatomic, readonly, copy) NSString *dateText;
@property (nonatomic, readonly, assign) BOOL missed;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGCallDetailBridge <NSObject>

- (TGCallDetailContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)peerName;
- (NSString *)kindText;
- (NSString *)callsHeader;
- (long long)userId;
- (void)confirmCall;
- (void)openConversation;
- (void)openProfile;

@end
