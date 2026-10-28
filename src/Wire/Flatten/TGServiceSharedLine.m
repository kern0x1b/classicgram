#import "TGServiceSharedLine.h"
#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSString *TGSharedLineString(NSString *value) {
	return value.length ? value : nil;
}

static NSString *TGSharedUserName(TDSharedUser *user) {
	NSString *first = TGSharedLineString(user.firstName);
	NSString *last = TGSharedLineString(user.lastName);
	if (first && last)
		return [NSString stringWithFormat:@"%@ %@", first, last];
	if (first)
		return first;
	if (last)
		return last;
	NSString *username = TGSharedLineString(user.username);
	return username ? [@"@" stringByAppendingString:username] : nil;
}

static NSString *TGSharedUsersName(NSArray<TDSharedUser *> *users) {
	NSMutableArray *names = [NSMutableArray array];
	for (TDSharedUser *user in users) {
		NSString *name = TGSharedUserName(user);
		if (name)
			[names addObject:name];
	}
	return names.count ? [names componentsJoinedByString:@", "] : nil;
}

static NSString *TGBotWriteAccessLine(TDBotWriteAccessAllowReason *reason) {
	switch (reason.kind) {
		case TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonLaunchedWebApp:
		case TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonAcceptedRequest:
			return TGStr_Notification_BotWriteAllowedRequest();
		case TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonConnectedWebsite: {
			NSString *domain = TGSharedLineString(((TDBotWriteAccessAllowReasonConnectedWebsite *)reason).domainName);
			if (domain)
				return TGStr_Notification_BotWriteAllowedWebsite(domain);
			break;
		}
		default:
			break;
	}
	return TGStr_Notification_BotWriteAllowedMenu();
}

NSString *TGServiceSharedLine(TDMessageContent *content, NSString *botName) {
	NSString *bot = TGSharedLineString(botName) ?: TGStr_Chat_ServiceBot();
	switch (content.kind) {
		case TDMessageContentKindMessageUsersShared: {
			NSString *shared = TGSharedUsersName(((TDMessageUsersShared *)content).users);
			return shared ? TGStr_Notification_RequestedPeer(shared, bot) : nil;
		}
		case TDMessageContentKindMessageChatShared: {
			NSString *title = TGSharedLineString(((TDMessageChatShared *)content).chat.title);
			return title ? TGStr_Notification_RequestedPeer(title, bot) : nil;
		}
		case TDMessageContentKindMessageBotWriteAccessAllowed:
			return TGBotWriteAccessLine(((TDMessageBotWriteAccessAllowed *)content).reason);
		default:
			return nil;
	}
}
