#import "TGClient+Business.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGBusinessDerivation.h"
#import "TGFlattenBusiness.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TDObject.h"

static const int32_t TGBusinessFailureCode = 500;

static TDError *TGBusinessFailure(NSString *message) {
	return [[TDError alloc] initWithCode:TGBusinessFailureCode message:message];
}

static NSDictionary *TGBusinessChatLinkFlattened(TDBusinessChatLink *link) {
	NSMutableDictionary *flat = [TGBizFlattenLink(link.rawJSON) mutableCopy];
	if (link.text)
		flat[@"formattedText"] = link.text;
	return flat;
}

static void TGBusinessParseMarkdown(TGClient *client, NSString *text, void (^completion)(TDFormattedText *, TDError *)) {
	TDFormattedText *plain = [[TDFormattedText alloc] initWithText:text entities:@[]];
	[client sendFunction:[[TDParseMarkdown alloc] initWithText:plain] typedCompletion:^(TDFormattedText *formatted, TDError *error) {
		completion(formatted, error);
	}];
}

@implementation TGClient (Business)

- (void)businessSettingsWithCompletion:(void (^)(TDBusinessInfo *, TDError *))completion {
	if (!completion)
		return;
	[self sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:[self.me[@"id"] longLongValue]]
		typedCompletion:^(TDUserFullInfo *full, TDError *error) {
			if (error != nil) {
				completion(nil, error);
				return;
			}
			completion(full.businessInfo, nil);
		}];
}

- (void)setBusinessAddress:(NSString *)address
				  latitude:(double)latitude
				 longitude:(double)longitude
				  hasPoint:(BOOL)hasPoint
				completion:(void (^)(TDError *))completion {
	TDSetBusinessLocation *function = [[TDSetBusinessLocation alloc] initWithLocation:TGBusinessLocationInput(address, latitude, longitude, hasPoint)];
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)setBusinessOpeningHours:(TDBusinessOpeningHours *)openingHours
					 completion:(void (^)(TDError *))completion {
	TDSetBusinessOpeningHours *function = [[TDSetBusinessOpeningHours alloc] initWithOpeningHours:openingHours];
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)setBusinessStartPageTitle:(NSString *)title
						  message:(NSString *)message
						  sticker:(TDSticker *)sticker
					   completion:(void (^)(TDError *))completion {
	TDSetBusinessStartPage *function = [[TDSetBusinessStartPage alloc] initWithStartPage:TGBusinessStartPageInput(title, message, sticker)];
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)businessChatLinksWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetBusinessChatLinks alloc] init] typedCompletion:^(TDBusinessChatLinks *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSMutableArray *out = [NSMutableArray array];
		for (TDBusinessChatLink *link in result.links)
			[out addObject:TGBusinessChatLinkFlattened(link)];
		completion(out, nil);
	}];
}

- (void)businessChatLinkCountMaxWithCompletion:(void (^)(NSInteger, TDError *))completion {
	if (!completion)
		return;
	[self sendFunction:[[TDGetOption alloc] initWithName:@"business_chat_link_count_max"] typedCompletion:^(TDOptionValue *value, TDError *error) {
		if (error != nil) {
			completion(0, error);
			return;
		}
		if (value.kind != TDOptionValueKindOptionValueInteger) {
			completion(0, TGBusinessFailure(TGStr_Business_LinksLoadFailed()));
			return;
		}
		completion(((TDOptionValueInteger *)value).value, nil);
	}];
}

- (void)createBusinessChatLinkWithText:(NSString *)text
								 title:(NSString *)title
							completion:(void (^)(NSDictionary *, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	TGBusinessParseMarkdown(self, text, ^(TDFormattedText *formatted, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			if (completion)
				completion(nil, error);
			return;
		}
		TDInputBusinessChatLink *linkInfo = [[TDInputBusinessChatLink alloc] initWithText:formatted title:title];
		[strongSelf sendFunction:[[TDCreateBusinessChatLink alloc] initWithLinkInfo:linkInfo]
			typedCompletion:^(TDBusinessChatLink *link, TDError *createError) {
				if (!completion)
					return;
				if (createError != nil) {
					completion(nil, createError);
					return;
				}
				completion(TGBusinessChatLinkFlattened(link), nil);
			}];
	});
}

- (void)editBusinessChatLink:(NSString *)link
						text:(NSString *)text
			   formattedText:(TDFormattedText *)formattedText
					   title:(NSString *)title
				  completion:(void (^)(TDError *))completion {
	__weak typeof(self) weakSelf = self;
	void (^doEdit)(TDFormattedText *, TDError *) = ^(TDFormattedText *formatted, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			if (completion)
				completion(error);
			return;
		}
		TDInputBusinessChatLink *linkInfo = [[TDInputBusinessChatLink alloc] initWithText:formatted title:title];
		[strongSelf sendFunction:[[TDEditBusinessChatLink alloc] initWithLink:link linkInfo:linkInfo]
			typedCompletion:^(__unused TDBusinessChatLink *edited, TDError *editError) {
				if (completion)
					completion(editError);
			}];
	};
	if (formattedText)
		doEdit(formattedText, nil);
	else
		TGBusinessParseMarkdown(self, text, doEdit);
}

- (void)deleteBusinessChatLink:(NSString *)link
					completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDDeleteBusinessChatLink alloc] initWithLink:link] typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)setBusinessGreetingMessage:(TDBusinessGreetingMessageSettings *)settings
						completion:(void (^)(TDError *))completion {
	TDSetBusinessGreetingMessageSettings *function = [[TDSetBusinessGreetingMessageSettings alloc] initWithGreetingMessageSettings:settings];
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)setBusinessAwayMessage:(TDBusinessAwayMessageSettings *)settings
					completion:(void (^)(TDError *))completion {
	TDSetBusinessAwayMessageSettings *function = [[TDSetBusinessAwayMessageSettings alloc] initWithAwayMessageSettings:settings];
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)businessConnectedBotWithCompletion:(void (^)(NSDictionary *, TDError *))completion {
	if (!completion)
		return;
	[self sendFunction:[[TDGetBusinessConnectedBot alloc] init] typedCompletion:^(TDBusinessConnectedBotInfo *info, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		TDBusinessConnectedBot *bot = info.bot;
		if (!bot) {
			completion(nil, nil);
			return;
		}
		completion(@{
			@"botUserId" : @(bot.botUserId),
			@"recipients" : TGBizRecipientsFrom(bot.recipients.rawJSON),
			@"rights" : TGBizRightsFrom(bot.rights.rawJSON),
		}, nil);
	}];
}

- (void)setBusinessConnectedBotUserId:(int64_t)botUserId
						   recipients:(NSDictionary *)recipients
							   rights:(NSDictionary *)rights
						   completion:(void (^)(TDError *))completion {
	TDSetBusinessConnectedBot *function = [[TDSetBusinessConnectedBot alloc] initWithBot:TGBusinessConnectedBotInput(botUserId, recipients, rights)];
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)deleteBusinessConnectedBotUserId:(int64_t)botUserId
							  completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDDeleteBusinessConnectedBot alloc] initWithBotUserId:botUserId] typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

@end
