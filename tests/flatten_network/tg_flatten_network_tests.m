#import "tg_flatten_network_tests.h"
#import "TGNetworkDerivation.h"
#import "TDNetworkType.h"
#import "TDOptionValueEmpty.h"
#import "TDOptionValueString.h"
#import "TDProxy.h"
#import "TDProxyType.h"
#import "TDProxyTypeHttp.h"
#import "TDProxyTypeSocks5.h"
#import "TDProxyTypeWeb.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenNetworkTestNetworkTypeForKindMapsKnownKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGNetworkTypeForKind(TDNetworkTypeKindNetworkTypeNone).kind == TDNetworkTypeKindNetworkTypeNone,
			"the none kind must map to the none network type");
	TGTestExpectTrue(&outcome, TGNetworkTypeForKind(TDNetworkTypeKindNetworkTypeMobile).kind == TDNetworkTypeKindNetworkTypeMobile,
			"the mobile kind must map to the mobile network type");
	TGTestExpectTrue(&outcome, TGNetworkTypeForKind(TDNetworkTypeKindNetworkTypeMobileRoaming).kind == TDNetworkTypeKindNetworkTypeMobileRoaming,
			"the mobile roaming kind must map to the mobile roaming network type");
	TGTestExpectTrue(&outcome, TGNetworkTypeForKind(TDNetworkTypeKindNetworkTypeWiFi).kind == TDNetworkTypeKindNetworkTypeWiFi,
			"the wifi kind must map to the wifi network type");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestNetworkTypeForKindMapsOtherAndUnknownToOther(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGNetworkTypeForKind(TDNetworkTypeKindNetworkTypeOther).kind == TDNetworkTypeKindNetworkTypeOther,
			"the other kind must map to the other network type");
	TGTestExpectTrue(&outcome, TGNetworkTypeForKind(TDNetworkTypeKindUnknown).kind == TDNetworkTypeKindNetworkTypeOther,
			"a kind this build cannot name must map to the other network type, not crash");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestOptionNumberReadsBooleanAndIntegerOnly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGNetworkOptionNumber(TGNetworkOptionBoolean(YES)) boolValue],
			"a boolean option value must read back as its boolean");
	TGTestExpectTrue(&outcome, ![TGNetworkOptionNumber(TGNetworkOptionBoolean(NO)) boolValue],
			"a false boolean option value must read back as false");
	TGTestExpectEqualInteger(&outcome, [TGNetworkOptionNumber(TGNetworkOptionInteger(42)) integerValue], 42,
			"an integer option value must read back as its number");
	TGTestExpectTrue(&outcome, TGNetworkOptionNumber([[TDOptionValueEmpty alloc] init]) == nil,
			"an empty option value must read back as nil, not a number");
	TGTestExpectTrue(&outcome, TGNetworkOptionNumber([[TDOptionValueString alloc] initWithValue:@"7"]) == nil,
			"a string option value must not be read as a number");
	TGTestExpectTrue(&outcome, TGNetworkOptionNumber(nil) == nil,
			"a nil option value must read back as nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyFormBuildsMtproto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDProxy *proxy = TGNetworkProxyForForm(@"proxy.example", 443, TDProxyTypeKindProxyTypeMtproto, @"deadbeef", nil, nil);

	TGTestExpectTrue(&outcome, [proxy.server isEqualToString:@"proxy.example"],
			"the proxy server must be the server the form was filled with");
	TGTestExpectEqualInteger(&outcome, proxy.port, 443, "the proxy port must be the port the form was filled with");
	TGTestExpectTrue(&outcome, proxy.type.kind == TDProxyTypeKindProxyTypeMtproto,
			"an \"mtproto\" form must build an mtproto proxy type");
	TGTestExpectTrue(&outcome, [TGNetworkProxySecret(proxy.type) isEqualToString:@"deadbeef"],
			"the mtproto secret must round-trip verbatim from the form");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyFormBuildsHttpAndSocks5WithCredentials(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDProxy *http = TGNetworkProxyForForm(@"http.example", 8080, TDProxyTypeKindProxyTypeHttp, nil, @"user", @"pass");
	TGTestExpectTrue(&outcome, http.type.kind == TDProxyTypeKindProxyTypeHttp,
			"an \"http\" form must build an http proxy type");
	TGTestExpectTrue(&outcome, [TGNetworkProxyUsername(http.type) isEqualToString:@"user"],
			"the http username must round-trip from the form");
	TGTestExpectTrue(&outcome, [TGNetworkProxyPassword(http.type) isEqualToString:@"pass"],
			"the http password must round-trip from the form");
	TGTestExpectTrue(&outcome, !((TDProxyTypeHttp *)http.type).httpOnly,
			"a proxy built from the form must not be marked http-only");

	TDProxy *socks = TGNetworkProxyForForm(@"socks.example", 1080, TDProxyTypeKindProxyTypeSocks5, @"ignored", @"", @"");
	TGTestExpectTrue(&outcome, socks.type.kind == TDProxyTypeKindProxyTypeSocks5,
			"a \"socks5\" form must build a socks5 proxy type");
	TGTestExpectTrue(&outcome, [TGNetworkProxyUsername(socks.type) isEqualToString:@""],
			"an empty socks5 username must stay empty");
	TGTestExpectTrue(&outcome, [TGNetworkProxySecret(socks.type) isEqualToString:@""],
			"a socks5 proxy must not carry the mtproto secret the form had filled in");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyKindIsUnsupportedWhenNotConfigurable(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGNetworkProxyKind(nil) == TDProxyTypeKindUnknown,
			"a proxy without a type must read back as unknown, never as a type it is not");
	TDProxyTypeWeb *web = [[TDProxyTypeWeb alloc] initWithPath:@"/" secret:@"s"];
	TGTestExpectTrue(&outcome, TGNetworkProxyKind(web) == TDProxyTypeKindProxyTypeWeb,
			"a web proxy is not a socks5, http or mtproto proxy, so it reads back as web");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyFieldsReadOnlyTheirOwnKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDProxy *mtproto = TGNetworkProxyForForm(@"m", 1, TDProxyTypeKindProxyTypeMtproto, @"secret", @"user", @"pass");
	TGTestExpectTrue(&outcome, [TGNetworkProxyUsername(mtproto.type) isEqualToString:@""],
			"an mtproto proxy has no username, so the username reads back empty");
	TGTestExpectTrue(&outcome, [TGNetworkProxyPassword(mtproto.type) isEqualToString:@""],
			"an mtproto proxy has no password, so the password reads back empty");

	TDProxy *http = TGNetworkProxyForForm(@"h", 1, TDProxyTypeKindProxyTypeHttp, @"secret", @"user", @"pass");
	TGTestExpectTrue(&outcome, [TGNetworkProxySecret(http.type) isEqualToString:@""],
			"an http proxy has no secret, so the secret reads back empty");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyFormRoundTripsThroughTypedFields(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	const TDProxyTypeKind kinds[] = {TDProxyTypeKindProxyTypeSocks5, TDProxyTypeKindProxyTypeHttp, TDProxyTypeKindProxyTypeMtproto};
	for (NSUInteger index = 0; index < sizeof(kinds) / sizeof(kinds[0]); index++) {
		TDProxyTypeKind kind = kinds[index];
		TDProxy *proxy = TGNetworkProxyForForm(@"relay.example", 9050, kind, @"abc123", @"name", @"word");
		TGTestExpectTrue(&outcome, TGNetworkProxyKind(proxy.type) == kind,
				"the kind a form was built with must read back unchanged");
		TGTestExpectTrue(&outcome, [proxy.server isEqualToString:@"relay.example"],
				"the server must read back unchanged for every kind");
		TGTestExpectEqualInteger(&outcome, proxy.port, 9050, "the port must read back unchanged for every kind");
	}

	return outcome;
}
