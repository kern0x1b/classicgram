#import "TGServiceSharedLine.h"
#import "TDMessageContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"
#import "TDBotWriteAccessAllowReason.h"

static NSString *TGSharedLineString(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : nil;
}

static NSString *TGSharedUserName(NSDictionary *user) {
	if (![user isKindOfClass:[NSDictionary class]])
		return nil;
	NSString *first = TGSharedLineString(TGFlattenDictOf(user)[@"first_name"]);
	NSString *last = TGSharedLineString(TGFlattenDictOf(user)[@"last_name"]);
	if (first && last)
		return [NSString stringWithFormat:@"%@ %@", first, last];
	if (first)
		return first;
	if (last)
		return last;
	NSString *username = TGSharedLineString(TGFlattenDictOf(user)[@"username"]);
	return username ? [@"@" stringByAppendingString:username] : nil;
}

static NSString *TGSharedUsersName(NSArray *users) {
	if (![users isKindOfClass:[NSArray class]] || ![TGFlattenCollectionOf(users) count])
		return nil;
	NSMutableArray *names = [NSMutableArray array];
	for (NSDictionary *user in TGFlattenCollectionOf(users)) {
		NSString *name = TGSharedUserName(user);
		if (name)
			[names addObject:name];
	}
	if (![TGFlattenCollectionOf(names) count])
		return nil;
	return [names componentsJoinedByString:@", "];
}

static NSString *TGBotWriteAccessLine(NSDictionary *content) {
	NSString *reason = TGSharedLineString(TGFlattenDictOf(TGFlattenDictOf(content)[@"reason"])[@"@type"]);
	if (TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonLaunchedWebApp ||
		TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonAcceptedRequest)
		return TGStr_Notification_BotWriteAllowedRequest();
	if (TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonConnectedWebsite) {
		NSString *domain = TGSharedLineString(TGFlattenDictOf(TGFlattenDictOf(content)[@"reason"])[@"domain_name"]);
		if (domain)
			return TGStr_Notification_BotWriteAllowedWebsite(domain);
	}
	return TGStr_Notification_BotWriteAllowedMenu();
}

NSString *TGServiceSharedLine(NSDictionary *content, NSString *ctype, NSString *botName) {
	if (![content isKindOfClass:[NSDictionary class]] || !TGFlattenLength(ctype))
		return nil;
	NSString *bot = TGSharedLineString(botName) ?: TGStr_Chat_ServiceBot();

	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	switch (contentKind) {
		case TDMessageContentKindMessageUsersShared: {
			NSString *shared = TGSharedUsersName(TGFlattenDictOf(content)[@"users"]);
			if (!shared)
				return nil;
			return TGStr_Notification_RequestedPeer(shared, bot);
		}
		case TDMessageContentKindMessageChatShared: {
			NSString *title = TGSharedLineString(TGFlattenDictOf(TGFlattenDictOf(content)[@"chat"])[@"title"]);
			if (!title)
				return nil;
			return TGStr_Notification_RequestedPeer(title, bot);
		}
		case TDMessageContentKindMessageBotWriteAccessAllowed:
			return TGBotWriteAccessLine(content);
		default:
			break;
	}
	return nil;
}
