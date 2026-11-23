#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGMessagesDerivation.h"
#import "TGQuickReplyService.h"

@implementation TGQuickReplyService

+ (void)addShortcutNamed:(NSString *)name markdownText:(NSString *)text completion:(void (^)(TDError *error))completion {
	[self parseMarkdownWithText:TGMessagesFormattedText(text, nil) completion:^(TDFormattedText *formatted, TDError *parseError) {
		if (parseError != nil) {
			completion(parseError);
			return;
		}
		TDInputMessageText *content = [[TDInputMessageText alloc] initWithText:formatted linkPreviewOptions:nil clearDraft:NO];
		[self addQuickReplyShortcutMessageWithShortcutName:name inputMessageContent:content completion:^(__unused TDQuickReplyMessage *message, TDError *error) {
			completion(error);
		}];
	}];
}

+ (void)editShortcutMessageWithShortcutId:(NSInteger)shortcutId messageId:(int64_t)messageId markdownText:(NSString *)text completion:(void (^)(TDError *error))completion {
	[self parseMarkdownWithText:TGMessagesFormattedText(text, nil) completion:^(TDFormattedText *formatted, TDError *parseError) {
		if (parseError != nil) {
			completion(parseError);
			return;
		}
		TDInputMessageText *content = [[TDInputMessageText alloc] initWithText:formatted linkPreviewOptions:nil clearDraft:NO];
		[self editQuickReplyMessageWithShortcutId:shortcutId messageId:messageId inputMessageContent:content completion:^(__unused TDOk *ok, TDError *error) {
			completion(error);
		}];
	}];
}

+ (void)deleteShortcutMessagesWithShortcutId:(NSInteger)shortcutId messageIds:(NSArray<NSNumber *> *)messageIds completion:(void (^)(TDError *error))completion {
	[self deleteQuickReplyShortcutMessagesWithShortcutId:shortcutId messageIds:messageIds completion:^(__unused TDOk *ok, TDError *error) {
		if (error == nil)
			[[TGClient shared] removeQuickReplyShortcutMessages:messageIds inShortcut:shortcutId];
		completion(error);
	}];
}

+ (void)reorderShortcutsWithIds:(NSArray<NSNumber *> *)shortcutIds completion:(void (^)(TDError *error))completion {
	[self reorderQuickReplyShortcutsWithShortcutIds:shortcutIds completion:^(__unused TDOk *ok, TDError *error) {
		if (error == nil)
			[[TGClient shared] setQuickReplyShortcutOrder:shortcutIds];
		completion(error);
	}];
}

+ (void)deleteShortcutWithId:(NSInteger)shortcutId completion:(void (^)(TDError *error))completion {
	[self deleteQuickReplyShortcutWithShortcutId:shortcutId completion:^(__unused TDOk *ok, TDError *error) {
		if (error == nil)
			[[TGClient shared] removeQuickReplyShortcutWithId:shortcutId];
		completion(error);
	}];
}

@end
