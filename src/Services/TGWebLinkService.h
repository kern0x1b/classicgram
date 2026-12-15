#import <Foundation/Foundation.h>

@class TDChat;
@class TDError;
@class TDHttpUrl;
@class TDInternalLinkType;
@class TDLinkPreview;
@class TDMessageLinkInfo;

@interface TGWebLinkService : NSObject

+ (void)publicLinkForUsername:(NSString *)username completion:(void (^)(NSString *_Nullable link, TDError *_Nullable error))completion;
+ (void)resolveInternalLinkWithUrl:(NSString *)url completion:(void (^)(TDInternalLinkType *_Nullable link, TDMessageLinkInfo *_Nullable messageInfo, TDError *_Nullable error))completion;
+ (void)chatForChatBoostLinkWithUrl:(NSString *)url completion:(void (^)(int64_t chatId, TDChat *_Nullable chat, TDError *_Nullable error))completion;
+ (void)openExternalLinkWithUrl:(NSString *)url
				   confirmation:(void (^)(NSString *target, NSString *_Nullable domain))confirmation
					 completion:(void (^)(TDHttpUrl *_Nullable opened, TDError *_Nullable error))completion;
+ (void)linkPreviewForText:(NSString *)text
					   url:(NSString *)url
		   forceSmallMedia:(BOOL)forceSmallMedia
		   forceLargeMedia:(BOOL)forceLargeMedia
			 showAboveText:(BOOL)showAboveText
				completion:(void (^)(TDLinkPreview *_Nullable preview, TDError *_Nullable error))completion;

@end

#import "TGWebLinkService+Facade.h"
