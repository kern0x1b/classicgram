#import "tg_call_rtc_servers_tests.h"
#import "TDFixtures.h"
#import "../../src/Calls/TGCallRtcServer.h"
#import "TDCallServer.h"

static NSDictionary *TGTestReflector(NSString *identifier, NSString *ip, NSString *ipv6, BOOL tcp) {
	return TDFixtureJSON(@"callServer", @{
		@"id" : identifier,
		@"ip_address" : ip,
		@"ipv6_address" : ipv6,
		@"port" : @(1400),
		@"type" : TDFixtureJSON(@"callServerTypeTelegramReflector", @{ @"peer_tag" : @"AAECAwQFBgcICQoLDA0ODw==", @"is_tcp" : @(tcp)}),
	});
}

static NSArray<TGCallRtcServer *> *TGTestServers(NSArray *wire, NSString *version) {
	NSMutableArray<TDCallServer *> *servers = [NSMutableArray array];
	for (NSDictionary *server in wire)
		[servers addObject:[TDCallServer objectWithJSON:server]];
	return [TGCallRtcServer serversForCallServers:servers version:version];
}

TGTestOutcome TGCallRtcServersTestReflectorBecomesTurnWithHexPeerTag(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TGCallRtcServer *> *result = TGTestServers(@[ TGTestReflector(@"7", @"91.108.9.1", @"", NO) ], @"9.0.0");
	TGCallRtcServer *server = result.firstObject;

	TGTestExpectTrue(&outcome, result.count == 1, "one reflector with one address must give exactly one server");
	TGTestExpectTrue(&outcome, server.isTurn && !server.isTcp,
			"a UDP reflector is offered to tgcalls as a UDP TURN server");
	TGTestExpectTrue(&outcome, [server.login isEqualToString:@"reflector"],
			"tgcalls recognises a Telegram reflector by the login \"reflector\"");
	TGTestExpectTrue(&outcome, [server.password isEqualToString:@"000102030405060708090a0b0c0d0e0f"],
			"the reflector's peer tag travels as its lowercase hex in the TURN password");
	TGTestExpectTrue(&outcome, [server.host isEqualToString:@"91.108.9.1"] && server.port == 1400,
			"host and port must be copied from the call server");
	TGTestExpectEqualInteger(&outcome, server.identifier, 1, "the only reflector ranks first");

	return outcome;
}

TGTestOutcome TGCallRtcServersTestReflectorIdsAreRankedByServerId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TGCallRtcServer *> *result = TGTestServers(@[ TGTestReflector(@"900", @"10.0.0.2", @"", NO), TGTestReflector(@"15", @"10.0.0.1", @"", NO) ], @"9.0.0");

	TGTestExpectTrue(&outcome, result.count == 2, "both reflectors must be kept");
	TGTestExpectTrue(&outcome, result[0].identifier == 2 && result[1].identifier == 1,
			"reflector ids are the one-based rank of the server id, compared numerically, as Telegram-iOS numbers them");

	return outcome;
}

TGTestOutcome TGCallRtcServersTestReflectorWithBothAddressesYieldsTwoEntries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TGCallRtcServer *> *result = TGTestServers(@[ TGTestReflector(@"3", @"91.108.9.1", @"2001:b28:f23d::1", NO) ], @"9.0.0");

	TGTestExpectTrue(&outcome, result.count == 2, "an IPv4 and an IPv6 address give one server each");
	TGTestExpectTrue(&outcome, [result[1].host isEqualToString:@"2001:b28:f23d::1"] && result[1].identifier == 1,
			"the IPv6 entry keeps the same reflector id");

	return outcome;
}

TGTestOutcome TGCallRtcServersTestTcpReflectorIsSkippedOutsideVersionTwelve(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TGCallRtcServer *> *result = TGTestServers(@[ TGTestReflector(@"3", @"91.108.9.1", @"", YES), TGTestReflector(@"4", @"91.108.9.2", @"", NO) ], @"9.0.0");

	TGTestExpectTrue(&outcome, result.count == 1 && [result[0].host isEqualToString:@"91.108.9.2"],
			"a TCP reflector only carries media for protocol 12.0.0");
	TGTestExpectTrue(&outcome, result.count == 1 && result[0].identifier == 2,
			"the skipped TCP reflector still takes its rank");

	return outcome;
}

TGTestOutcome TGCallRtcServersTestTcpReflectorIsKeptForVersionTwelve(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TGCallRtcServer *> *result = TGTestServers(@[ TGTestReflector(@"3", @"91.108.9.1", @"", YES) ], @"12.0.0");

	TGTestExpectTrue(&outcome, result.count == 1 && result[0].isTcp && result[0].isTurn,
			"protocol 12.0.0 reaches a TCP reflector as a TCP TURN server");

	return outcome;
}

TGTestOutcome TGCallRtcServersTestWebrtcServerSplitsIntoStunAndTurn(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *webrtc = TDFixtureJSON(@"callServer", @{
		@"id" : @"11",
		@"ip_address" : @"149.154.1.1",
		@"ipv6_address" : @"",
		@"port" : @(3478),
		@"type" : TDFixtureJSON(@"callServerTypeWebrtc", @{ @"username" : @"user", @"password" : @"secret", @"supports_turn" : @YES, @"supports_stun" : @YES}),
	});
	NSArray<TGCallRtcServer *> *result = TGTestServers(@[ webrtc ], @"9.0.0");

	TGTestExpectTrue(&outcome, result.count == 2, "a server that does both STUN and TURN is offered as both");
	TGTestExpectTrue(&outcome, !result[0].isTurn && result[0].login.length == 0 && result[0].identifier == 0,
			"the STUN entry carries no credentials and no reflector id");
	TGTestExpectTrue(&outcome, result[1].isTurn && [result[1].login isEqualToString:@"user"] && [result[1].password isEqualToString:@"secret"],
			"the TURN entry carries the server's own credentials");

	return outcome;
}

TGTestOutcome TGCallRtcServersTestNoServersYieldNoEntries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTestServers(@[], @"9.0.0").count == 0, "an empty server list must give no servers");

	return outcome;
}
