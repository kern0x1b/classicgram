#import "TGClient+Business.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGBusinessDerivation.h"
#import "TGFlattenBusiness.h"
#import "TGStrings.h"
#import "TDError.h"
#import "TDOk.h"
#import "TDObject.h"
#import "TDFormattedText.h"
#import "TDGetUserFullInfo.h"
#import "TDUserFullInfo.h"
#import "TDBusinessInfo.h"
#import "TDBusinessGreetingMessageSettings.h"
#import "TDBusinessAwayMessageSettings.h"
#import "TDBusinessLocation.h"
#import "TDBusinessOpeningHours.h"
#import "TDBusinessStartPage.h"
#import "TDSetBusinessLocation.h"
#import "TDSetBusinessOpeningHours.h"
#import "TDSetBusinessStartPage.h"
#import "TDInputBusinessStartPage.h"
#import "TDSetBusinessGreetingMessageSettings.h"
#import "TDSetBusinessAwayMessageSettings.h"
#import "TDGetBusinessChatLinks.h"
#import "TDBusinessChatLinks.h"
#import "TDBusinessChatLink.h"
#import "TDCreateBusinessChatLink.h"
#import "TDEditBusinessChatLink.h"
#import "TDDeleteBusinessChatLink.h"
#import "TDInputBusinessChatLink.h"
#import "TDGetOption.h"
#import "TDOptionValue.h"
#import "TDOptionValueInteger.h"
#import "TDParseMarkdown.h"
#import "TDGetBusinessConnectedBot.h"
#import "TDBusinessConnectedBotInfo.h"
#import "TDBusinessConnectedBot.h"
#import "TDBusinessRecipients.h"
#import "TDBusinessBotRights.h"
#import "TDSetBusinessConnectedBot.h"
#import "TDDeleteBusinessConnectedBot.h"

static const int32_t TGBusinessFailureCode = 500;

static TDError *TGBusinessFailure(NSString *message) {
	return [[TDError alloc] initWithCode:TGBusinessFailureCode message:message];
}

static NSDictionary *TGBizDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSDictionary *TGBizGreetingFrom(NSDictionary *greeting) {
	if (!greeting)
		return nil;
	return @{
		@"enabled" : @YES,
		@"shortcutId" : @([greeting[@"shortcut_id"] integerValue]),
		@"recipients" : TGBizRecipientsFrom(TGBizDict(greeting[@"recipients"])),
		@"inactivityDays" : @([greeting[@"inactivity_days"] integerValue]),
	};
}

static NSDictionary *TGBizLocationFrom(NSDictionary *location) {
	if (!location)
		return nil;
	NSDictionary *point = TGBizDict(location[@"location"]);
	return @{
		@"address" : [location[@"address"] isKindOfClass:NSString.class] ? location[@"address"] : @"",
		@"hasPoint" : @(point != nil),
		@"latitude" : point[@"latitude"] ?: @0,
		@"longitude" : point[@"longitude"] ?: @0,
	};
}

static NSDictionary *TGBizStartPageFrom(NSDictionary *page) {
	if (!page)
		return nil;
	return @{
		@"title" : [page[@"title"] isKindOfClass:NSString.class] ? page[@"title"] : @"",
		@"message" : [page[@"message"] isKindOfClass:NSString.class] ? page[@"message"] : @"",
		@"sticker" : TGBizDict(page[@"sticker"]) ?: [NSNull null],
	};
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

- (void)businessSettingsWithCompletion:(void (^)(NSDictionary *, TDError *))completion {
	if (!completion)
		return;
	[self sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:[self.me[@"id"] longLongValue]]
		typedCompletion:^(TDUserFullInfo *full, TDError *error) {
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSDictionary *info = full.businessInfo.rawJSON;
			NSDictionary *greeting = TGBizGreetingFrom(TGBizDict(info[@"greeting_message_settings"]));
			NSDictionary *away = TGBizAwayFrom(TGBizDict(info[@"away_message_settings"]));
			NSDictionary *location = TGBizLocationFrom(TGBizDict(info[@"location"]));
			NSDictionary *hours = TGBizOpeningHoursFrom(TGBizDict(info[@"opening_hours"]));
			NSDictionary *startPage = TGBizStartPageFrom(TGBizDict(info[@"start_page"]));
			NSMutableDictionary *out = [NSMutableDictionary dictionary];
			out[@"greeting"] = greeting ?: @{@"enabled" : @NO};
			out[@"away"] = away ?: @{@"enabled" : @NO};
			out[@"location"] = location ?: @{@"address" : @"",
				@"hasPoint" : @NO};
			out[@"hours"] = hours ?: @{@"timeZoneId" : @"",
				@"days" : @[],
				@"hasComplexSchedule" : @NO};
			out[@"startPage"] = startPage ?: @{@"title" : @"", @"message" : @"", @"sticker" : [NSNull null]};
			completion(out, nil);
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

- (void)setBusinessOpeningHoursTimeZoneId:(NSString *)timeZoneId
									 days:(NSArray *)days
							   completion:(void (^)(TDError *))completion {
	TDSetBusinessOpeningHours *function = [[TDSetBusinessOpeningHours alloc] initWithOpeningHours:TGBusinessOpeningHoursInput(timeZoneId, days)];
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)setBusinessStartPageTitle:(NSString *)title
						  message:(NSString *)message
						  sticker:(NSDictionary *)sticker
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

- (void)setBusinessGreetingMessage:(NSDictionary *)settings
						completion:(void (^)(TDError *))completion {
	TDBusinessGreetingMessageSettings *greeting = TGBusinessGreetingInput(settings);
	if (!greeting) {
		if (completion)
			completion(TGBusinessFailure(TGStr_Login_UnknownError()));
		return;
	}
	TDSetBusinessGreetingMessageSettings *function = [[TDSetBusinessGreetingMessageSettings alloc] initWithGreetingMessageSettings:greeting];
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)setBusinessAwayMessage:(NSDictionary *)settings
					completion:(void (^)(TDError *))completion {
	TDBusinessAwayMessageSettings *away = TGBusinessAwayInput(settings);
	if (!away) {
		if (completion)
			completion(TGBusinessFailure(TGStr_Login_UnknownError()));
		return;
	}
	TDSetBusinessAwayMessageSettings *function = [[TDSetBusinessAwayMessageSettings alloc] initWithAwayMessageSettings:away];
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
