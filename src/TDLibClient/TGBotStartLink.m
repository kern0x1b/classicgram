#import "TGBotStartLink.h"
#import "TDLib.h"

@interface TGBotStartLink ()

@property (nonatomic, assign) TGBotStartLinkKind kind;
@property (nonatomic, copy, nullable) NSString *username;
@property (nonatomic, copy, nullable) NSString *parameter;
@property (nonatomic, assign) BOOL autostart;
@property (nonatomic, strong, nullable) TDChatAdministratorRights *administratorRights;

@end

@implementation TGBotStartLink

+ (nullable instancetype)linkForType:(nullable TDInternalLinkType *)type {
	if (!type)
		return nil;
	switch (type.kind) {
		case TDInternalLinkTypeKindInternalLinkTypeBotStart: {
			TDInternalLinkTypeBotStart *start = (TDInternalLinkTypeBotStart *)type;
			TGBotStartLink *link = [[self alloc] init];
			link.kind = TGBotStartLinkKindPrivate;
			link.username = start.botUsername;
			link.parameter = start.startParameter;
			link.autostart = start.autostart;
			return link;
		}
		case TDInternalLinkTypeKindInternalLinkTypeBotStartInGroup: {
			TDInternalLinkTypeBotStartInGroup *group = (TDInternalLinkTypeBotStartInGroup *)type;
			TGBotStartLink *link = [[self alloc] init];
			link.kind = TGBotStartLinkKindGroup;
			link.username = group.botUsername;
			link.parameter = group.startParameter;
			link.administratorRights = group.administratorRights;
			return link;
		}
		case TDInternalLinkTypeKindInternalLinkTypeBotAddToChannel: {
			TDInternalLinkTypeBotAddToChannel *channel = (TDInternalLinkTypeBotAddToChannel *)type;
			TGBotStartLink *link = [[self alloc] init];
			link.kind = TGBotStartLinkKindChannel;
			link.username = channel.botUsername;
			link.administratorRights = channel.administratorRights;
			return link;
		}
		default:
			return nil;
	}
}

@end
