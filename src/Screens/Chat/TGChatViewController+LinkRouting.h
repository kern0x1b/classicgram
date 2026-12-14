#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (LinkRouting)
- (void)resolveAndOpenLink:(NSString *)url;
- (BOOL)routeInternalLink:(TDInternalLinkType *)link originalUrl:(NSString *)originalUrl;
- (BOOL)routeSettingsLink:(TDSettingsSection *)section;
- (void)explainUnsupportedLink:(NSString *)url;
- (void)openChatId:(int64_t)targetChatId title:(NSString *)title isGroup:(BOOL)isGroup;
- (void)openChatId:(int64_t)targetChatId
			 title:(NSString *)title
		   isGroup:(BOOL)isGroup
	  focusMessage:(int64_t)messageId;
- (void)openChatId:(int64_t)targetChatId
			 title:(NSString *)title
		   isGroup:(BOOL)isGroup
	  focusMessage:(int64_t)messageId
		completion:(void (^)(TGChatViewController *chat))completion;

@end
