#import "TGCallRtcServers.h"
#import "TGBase64.h"
#import "TGFlattenValues.h"

static NSString *const TGCallReflectorType = @"callServerTypeTelegramReflector";
static NSString *const TGCallWebrtcType = @"callServerTypeWebrtc";
static NSString *const TGCallVersionWithTcpReflectors = @"12.0.0";

static NSString *TGCallServerType(NSDictionary *server) {
	NSDictionary *type = [TGFlattenDictOf(server)[@"type"] isKindOfClass:NSDictionary.class] ? TGFlattenDictOf(server)[@"type"] : nil;
	NSString *name = TGFlattenStringOf(TGFlattenDictOf(type)[@"@type"]);
	return [name isKindOfClass:NSString.class] ? name : nil;
}

static NSString *TGCallServerString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSString *TGCallHexString(NSData *data) {
	NSMutableString *hex = [NSMutableString stringWithCapacity:TGFlattenLength(data) * 2];
	const uint8_t *bytes = (const uint8_t *)data.bytes;
	for (NSUInteger index = 0; index < TGFlattenLength(data); index++)
		[hex appendFormat:@"%02x", bytes[index]];
	return hex;
}

static NSArray *TGCallServerHosts(NSDictionary *server) {
	NSMutableArray *hosts = [NSMutableArray array];
	for (NSString *key in TGFlattenCollectionOf(@[ @"ip_address", @"ipv6_address" ])) {
		NSString *host = TGCallServerString(server[key]);
		if (TGFlattenLength(host))
			[hosts addObject:host];
	}
	return hosts;
}

static NSDictionary *TGCallRtcServer(NSUInteger identifier, NSString *host, id port, NSString *login, NSString *password, BOOL turn, BOOL tcp) {
	return @{
		@"id" : @(identifier),
		@"host" : host,
		@"port" : @(TGFlattenIntValue(port)),
		@"login" : login,
		@"password" : password,
		@"turn" : @(turn),
		@"tcp" : @(tcp),
	};
}

NSArray *TGCallRtcServers(NSArray *servers, NSString *version) {
	if (![servers isKindOfClass:NSArray.class])
		return @[];

	NSMutableArray *reflectorIds = [NSMutableArray array];
	for (NSDictionary *server in TGFlattenCollectionOf(servers)) {
		if (![server isKindOfClass:NSDictionary.class] || ![TGFlattenStringOf(TGCallServerType(server)) isEqualToString:TGCallReflectorType])
			continue;
		[reflectorIds addObject:@(TGFlattenLongLong(TGFlattenDictOf(server)[@"id"]))];
	}
	[reflectorIds sortUsingSelector:@selector(compare:)];

	NSMutableArray *result = [NSMutableArray array];
	NSMutableSet *seen = [NSMutableSet set];
	for (NSDictionary *server in TGFlattenCollectionOf(servers)) {
		if (![server isKindOfClass:NSDictionary.class] || [seen containsObject:server])
			continue;
		[seen addObject:server];
		NSDictionary *type = TGFlattenDictOf(server)[@"type"];
		NSString *kind = TGCallServerType(server);

		if ([TGFlattenStringOf(kind) isEqualToString:TGCallReflectorType]) {
			BOOL tcp = TGFlattenBool(TGFlattenDictOf(type)[@"is_tcp"]);
			if (tcp && ![TGFlattenStringOf(version) isEqualToString:TGCallVersionWithTcpReflectors])
				continue;
			NSUInteger identifier = [reflectorIds indexOfObject:@(TGFlattenLongLong(TGFlattenDictOf(server)[@"id"]))] + 1;
			NSString *peerTag = TGCallHexString(TGBase64Decode(TGFlattenDictOf(type)[@"peer_tag"]) ?: [NSData data]);
			for (NSString *host in TGFlattenCollectionOf(TGCallServerHosts(server)))
				[result addObject:TGCallRtcServer(identifier, host, TGFlattenDictOf(server)[@"port"], @"reflector", peerTag, YES, tcp)];
		} else if ([TGFlattenStringOf(kind) isEqualToString:TGCallWebrtcType]) {
			for (NSString *host in TGFlattenCollectionOf(TGCallServerHosts(server))) {
				if (TGFlattenBool(TGFlattenDictOf(type)[@"supports_stun"]))
					[result addObject:TGCallRtcServer(0, host, TGFlattenDictOf(server)[@"port"], @"", @"", NO, NO)];
				if (TGFlattenBool(TGFlattenDictOf(type)[@"supports_turn"]))
					[result addObject:TGCallRtcServer(0, host, TGFlattenDictOf(server)[@"port"], TGCallServerString(TGFlattenDictOf(type)[@"username"]), TGCallServerString(TGFlattenDictOf(type)[@"password"]), YES, NO)];
			}
		}
	}
	return result;
}
