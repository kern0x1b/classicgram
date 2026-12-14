#import "TGCallRtcServer.h"
#import "TGCallsEngineLoader.h"
#import "TGCallsEngineSession.h"
#import "TDLib.h"

static NSString *const TGCallReflectorLogin = @"reflector";
static NSString *const TGCallVersionWithTcpReflectors = @"12.0.0";

static NSString *TGCallHexString(NSData *data) {
	NSMutableString *hex = [NSMutableString stringWithCapacity:data.length * 2];
	const uint8_t *bytes = (const uint8_t *)data.bytes;
	for (NSUInteger index = 0; index < data.length; index++)
		[hex appendFormat:@"%02x", bytes[index]];
	return hex;
}

static NSArray<NSString *> *TGCallServerHosts(TDCallServer *server) {
	NSMutableArray<NSString *> *hosts = [NSMutableArray array];
	for (NSString *host in @[ server.ipAddress, server.ipv6Address ]) {
		if (host.length)
			[hosts addObject:host];
	}
	return hosts;
}

@implementation TGCallRtcServer

+ (NSArray *)libraryVersions {
	return [TGCallsEngineClass() libraryVersions] ?: @[];
}

+ (int32_t)maxLayer {
	return [TGCallsEngineClass() maxLayer];
}

- (instancetype)initWithIdentifier:(NSInteger)identifier
							  host:(NSString *)host
							  port:(NSInteger)port
							 login:(NSString *)login
						  password:(NSString *)password
							isTurn:(BOOL)isTurn
							 isTcp:(BOOL)isTcp {
	self = [super init];
	if (self) {
		_identifier = identifier;
		_host = host;
		_port = port;
		_login = login;
		_password = password;
		_isTurn = isTurn;
		_isTcp = isTcp;
	}
	return self;
}

+ (NSArray<TGCallRtcServer *> *)serversForCallServers:(NSArray<TDCallServer *> *)servers
											  version:(NSString *)version {
	NSMutableArray<NSNumber *> *reflectorIds = [NSMutableArray array];
	for (TDCallServer *server in servers) {
		if (server.type.kind == TDCallServerTypeKindCallServerTypeTelegramReflector)
			[reflectorIds addObject:@(server.identifier)];
	}
	[reflectorIds sortUsingSelector:@selector(compare:)];

	NSMutableArray<TGCallRtcServer *> *result = [NSMutableArray array];
	for (TDCallServer *server in servers) {
		if (server.type.kind == TDCallServerTypeKindCallServerTypeTelegramReflector) {
			TDCallServerTypeTelegramReflector *reflector = (TDCallServerTypeTelegramReflector *)server.type;
			if (reflector.isTcp && ![version isEqualToString:TGCallVersionWithTcpReflectors])
				continue;
			NSInteger identifier = (NSInteger)[reflectorIds indexOfObject:@(server.identifier)] + 1;
			for (NSString *host in TGCallServerHosts(server))
				[result addObject:[[self alloc] initWithIdentifier:identifier
															  host:host
															  port:server.port
															 login:TGCallReflectorLogin
														  password:TGCallHexString(reflector.peerTag)
															isTurn:YES
															 isTcp:reflector.isTcp]];
		} else if (server.type.kind == TDCallServerTypeKindCallServerTypeWebrtc) {
			TDCallServerTypeWebrtc *webrtc = (TDCallServerTypeWebrtc *)server.type;
			for (NSString *host in TGCallServerHosts(server)) {
				if (webrtc.supportsStun)
					[result addObject:[[self alloc] initWithIdentifier:0
																  host:host
																  port:server.port
																 login:@""
															  password:@""
																isTurn:NO
																 isTcp:NO]];
				if (webrtc.supportsTurn)
					[result addObject:[[self alloc] initWithIdentifier:0
																  host:host
																  port:server.port
																 login:webrtc.username
															  password:webrtc.password
																isTurn:YES
																 isTcp:NO]];
			}
		}
	}
	return result;
}

@end
