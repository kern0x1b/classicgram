#import "TGClient+Private.h"
#import "TGClient+AiWriting.h"
#import "TGClient+TDSenders.h"
#import "TDLib.h"

NSString *const TGAiWritingStylesDidChangeNotification =
	@"TGAiWritingStylesDidChangeNotification";

@implementation TGClient (AiWriting)

#pragma mark - ai text composition

- (void)summarizeMessage:(int64_t)messageId
					 inChat:(int64_t)chatId
		translateToLanguageCode:(NSString *)languageCode
						   tone:(NSString *)tone
					 completion:(void (^)(NSString *, NSString *))completion {
	[self tdSummarizeMessageWithChatId:chatId
								   messageId:messageId
					 translateToLanguageCode:languageCode ?: @""
										tone:tone ?: @""
								  completion:^(TDFormattedText *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error.message);
			return;
		}
		NSString *out = result.text;
		completion(out.length ? out : nil, @"");
	}];
}

#pragma mark - text composition styles ("tones")

- (NSArray *)cachedTextCompositionStyles {
	return self.textCompositionStyles ?: @[];
}

- (void)resetAiWritingCachesForAccountSwitch {
	self.textCompositionStyles = nil;
}

@end
