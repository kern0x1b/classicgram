#import "tg_flatten_network_tests.h"
#import "../../src/Wire/Flatten/TGFlattenNetwork.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenNetworkTestNetworkTypeNameMapsKnownKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGNetNetworkTypeName(@"none") isEqualToString:@"networkTypeNone"],
			"\"none\" must map to networkTypeNone");
	TGTestExpectTrue(&outcome, [TGNetNetworkTypeName(@"mobile") isEqualToString:@"networkTypeMobile"],
			"\"mobile\" must map to networkTypeMobile");
	TGTestExpectTrue(&outcome,
			[TGNetNetworkTypeName(@"mobileroaming") isEqualToString:@"networkTypeMobileRoaming"],
			"\"mobileroaming\" must map to networkTypeMobileRoaming");
	TGTestExpectTrue(&outcome, [TGNetNetworkTypeName(@"roaming") isEqualToString:@"networkTypeMobileRoaming"],
			"\"roaming\" is an alias for mobileroaming and must map to networkTypeMobileRoaming");
	TGTestExpectTrue(&outcome, [TGNetNetworkTypeName(@"wifi") isEqualToString:@"networkTypeWiFi"],
			"\"wifi\" must map to networkTypeWiFi");
	TGTestExpectTrue(&outcome, [TGNetNetworkTypeName(@"WiFi") isEqualToString:@"networkTypeWiFi"],
			"the mapper must be case-insensitive on its input, so \"WiFi\" also maps to networkTypeWiFi");
	TGTestExpectTrue(&outcome, [TGNetNetworkTypeName(@"MOBILE") isEqualToString:@"networkTypeMobile"],
			"the mapper must be case-insensitive on its input, so \"MOBILE\" also maps to networkTypeMobile");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestNetworkTypeNameFallsBackForUnknownOrNilKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGNetNetworkTypeName(@"cellular") isEqualToString:@"networkTypeOther"],
			"an unrecognised network kind must fall back to networkTypeOther, not crash");
	TGTestExpectTrue(&outcome, [TGNetNetworkTypeName(@"") isEqualToString:@"networkTypeOther"],
			"an empty network kind must fall back to networkTypeOther");
	TGTestExpectTrue(&outcome, [TGNetNetworkTypeName(nil) isEqualToString:@"networkTypeOther"],
			"a nil network kind must fall back to networkTypeOther, not crash");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyTypeObjectBuildsMtproto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *full = @{@"type" : @"mtproto", @"secret" : @"deadbeef"};
	NSDictionary *object = TGNetProxyTypeObject(full);

	TGTestExpectTrue(&outcome, [object[@"@type"] isEqualToString:@"proxyTypeMtproto"],
			"a flat proxy of type \"mtproto\" must build a proxyTypeMtproto TDLib object");
	TGTestExpectTrue(&outcome, [object[@"secret"] isEqualToString:@"deadbeef"],
			"the mtproto object's secret must round-trip verbatim from the flat dict");

	NSDictionary *missing = @{@"type" : @"mtproto"};
	NSDictionary *missingObject = TGNetProxyTypeObject(missing);
	TGTestExpectTrue(&outcome, [missingObject[@"secret"] isEqualToString:@""],
			"a missing secret must default to an empty string, not nil or crash");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyTypeObjectBuildsHttp(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *full = @{@"type" : @"http",
		@"username" : @"alice",
		@"password" : @"s3cret",
		@"httpOnly" : @YES};
	NSDictionary *object = TGNetProxyTypeObject(full);

	TGTestExpectTrue(&outcome, [object[@"@type"] isEqualToString:@"proxyTypeHttp"],
			"a flat proxy of type \"http\" must build a proxyTypeHttp TDLib object");
	TGTestExpectTrue(&outcome, [object[@"username"] isEqualToString:@"alice"],
			"the http object's username must round-trip verbatim");
	TGTestExpectTrue(&outcome, [object[@"password"] isEqualToString:@"s3cret"],
			"the http object's password must round-trip verbatim");
	TGTestExpectTrue(&outcome, [object[@"http_only"] boolValue],
			"the http object's http_only must round-trip from httpOnly when YES");

	NSDictionary *missing = @{@"type" : @"http"};
	NSDictionary *missingObject = TGNetProxyTypeObject(missing);
	TGTestExpectTrue(&outcome, [missingObject[@"username"] isEqualToString:@""],
			"a missing username must default to an empty string");
	TGTestExpectTrue(&outcome, [missingObject[@"password"] isEqualToString:@""],
			"a missing password must default to an empty string");
	TGTestExpectTrue(&outcome, ![missingObject[@"http_only"] boolValue],
			"a missing httpOnly must default to NO");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyTypeObjectFallsBackToSocks5(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *explicit = @{@"type" : @"socks5", @"username" : @"bob", @"password" : @"hunter2"};
	NSDictionary *explicitObject = TGNetProxyTypeObject(explicit);
	TGTestExpectTrue(&outcome, [explicitObject[@"@type"] isEqualToString:@"proxyTypeSocks5"],
			"a flat proxy of type \"socks5\" must build a proxyTypeSocks5 TDLib object");
	TGTestExpectTrue(&outcome, [explicitObject[@"username"] isEqualToString:@"bob"],
			"the socks5 object's username must round-trip verbatim");

	NSDictionary *unknown = @{@"type" : @"wireguard"};
	NSDictionary *unknownObject = TGNetProxyTypeObject(unknown);
	TGTestExpectTrue(&outcome, [unknownObject[@"@type"] isEqualToString:@"proxyTypeSocks5"],
			"an unrecognised proxy type must fall back to proxyTypeSocks5, not crash");

	NSDictionary *missingType = @{@"username" : @"carol"};
	NSDictionary *missingTypeObject = TGNetProxyTypeObject(missingType);
	TGTestExpectTrue(&outcome, [missingTypeObject[@"@type"] isEqualToString:@"proxyTypeSocks5"],
			"a missing proxy type must also fall back to proxyTypeSocks5");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyDictParsesMtprotoFromTDLibObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *proxy = @{@"server" : @"1.2.3.4",
		@"port" : @443,
		@"type" : @{@"@type" : @"proxyTypeMtproto", @"secret" : @"cafebabe"}};
	NSDictionary *flat = TGNetProxyDict(proxy, nil);

	TGTestExpectTrue(&outcome, [flat[@"server"] isEqualToString:@"1.2.3.4"],
			"the flat dict's server must round-trip from the TDLib proxy's server");
	TGTestExpectEqualInteger(&outcome, [flat[@"port"] integerValue], 443,
			"the flat dict's port must round-trip from the TDLib proxy's port");
	TGTestExpectTrue(&outcome, [flat[@"type"] isEqualToString:@"mtproto"],
			"a proxyTypeMtproto TDLib type must flatten to the \"mtproto\" kind string");
	TGTestExpectTrue(&outcome, [flat[@"secret"] isEqualToString:@"cafebabe"],
			"the flat dict's secret must round-trip from the mtproto type's secret");
	TGTestExpectTrue(&outcome, [flat[@"username"] isEqualToString:@""],
			"an mtproto proxy has no username, so it must flatten to an empty string, not nil");
	TGTestExpectTrue(&outcome, flat[@"id"] == nil,
			"with no added-proxy metadata, the flat dict must carry no id key at all");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyDictParsesHttpFromTDLibObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *proxy = @{@"server" : @"proxy.example.com",
		@"port" : @8080,
		@"type" : @{@"@type" : @"proxyTypeHttp",
			@"username" : @"alice",
			@"password" : @"s3cret",
			@"http_only" : @YES}};
	NSDictionary *flat = TGNetProxyDict(proxy, nil);

	TGTestExpectTrue(&outcome, [flat[@"type"] isEqualToString:@"http"],
			"a proxyTypeHttp TDLib type must flatten to the \"http\" kind string");
	TGTestExpectTrue(&outcome, [flat[@"username"] isEqualToString:@"alice"],
			"the flat dict's username must round-trip from the http type's username");
	TGTestExpectTrue(&outcome, [flat[@"password"] isEqualToString:@"s3cret"],
			"the flat dict's password must round-trip from the http type's password");
	TGTestExpectTrue(&outcome, [flat[@"httpOnly"] boolValue],
			"the flat dict's httpOnly must round-trip from the http type's http_only when YES");
	TGTestExpectTrue(&outcome, [flat[@"secret"] isEqualToString:@""],
			"an http proxy has no secret, so it must flatten to an empty string, not nil");

	NSDictionary *missingFields = @{@"server" : @"proxy.example.com",
		@"port" : @8080,
		@"type" : @{@"@type" : @"proxyTypeHttp"}};
	NSDictionary *missingFlat = TGNetProxyDict(missingFields, nil);
	TGTestExpectTrue(&outcome, [missingFlat[@"username"] isEqualToString:@""],
			"a missing http username must flatten to an empty string");
	TGTestExpectTrue(&outcome, ![missingFlat[@"httpOnly"] boolValue],
			"a missing http_only must flatten to NO");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyDictParsesSocks5FromTDLibObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *proxy = @{@"server" : @"10.0.0.1",
		@"port" : @1080,
		@"type" : @{@"@type" : @"proxyTypeSocks5", @"username" : @"bob", @"password" : @"hunter2"}};
	NSDictionary *flat = TGNetProxyDict(proxy, nil);

	TGTestExpectTrue(&outcome, [flat[@"type"] isEqualToString:@"socks5"],
			"a proxyTypeSocks5 TDLib type must flatten to the \"socks5\" kind string");
	TGTestExpectTrue(&outcome, [flat[@"username"] isEqualToString:@"bob"],
			"the flat dict's username must round-trip from the socks5 type's username");
	TGTestExpectTrue(&outcome, [flat[@"password"] isEqualToString:@"hunter2"],
			"the flat dict's password must round-trip from the socks5 type's password");

	NSDictionary *noType = @{@"server" : @"10.0.0.1", @"port" : @1080};
	NSDictionary *noTypeFlat = TGNetProxyDict(noType, nil);
	TGTestExpectTrue(&outcome, [noTypeFlat[@"type"] isEqualToString:@"socks5"],
			"a proxy with no type sub-object at all must flatten to the \"socks5\" kind as a safe default");
	TGTestExpectTrue(&outcome, [noTypeFlat[@"username"] isEqualToString:@""],
			"a proxy with no type sub-object must still produce an empty username, not crash");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyDictReturnsNilForNonDictionaryInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGNetProxyDict(nil, nil) == nil,
			"a nil TDLib proxy must flatten to nil, not crash or fabricate a dictionary");
	TGTestExpectTrue(&outcome, TGNetProxyDict((NSDictionary *)@"not a dictionary", nil) == nil,
			"a non-dictionary TDLib proxy must flatten to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestAddedProxyDictMergesAddedFields(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *added = @{@"id" : @7,
		@"is_enabled" : @YES,
		@"comment" : @"work proxy",
		@"last_used_date" : @123456,
		@"proxy" : @{@"server" : @"1.2.3.4",
			@"port" : @443,
			@"type" : @{@"@type" : @"proxyTypeMtproto", @"secret" : @"cafebabe"}}};
	NSDictionary *flat = TGNetAddedProxyDict(added);

	TGTestExpectEqualInteger(&outcome, [flat[@"id"] integerValue], 7,
			"the merged dict's id must round-trip from the added proxy's id");
	TGTestExpectTrue(&outcome, [flat[@"isEnabled"] boolValue],
			"the merged dict's isEnabled must round-trip from is_enabled when YES");
	TGTestExpectTrue(&outcome, [flat[@"comment"] isEqualToString:@"work proxy"],
			"the merged dict's comment must round-trip verbatim");
	TGTestExpectEqualInteger(&outcome, [flat[@"lastUsedDate"] integerValue], 123456,
			"the merged dict's lastUsedDate must round-trip from last_used_date");
	TGTestExpectTrue(&outcome, [flat[@"secret"] isEqualToString:@"cafebabe"],
			"the merged dict must still carry the inner proxy's own fields, like secret");

	NSDictionary *sparse = @{@"proxy" : @{@"server" : @"1.2.3.4",
		@"port" : @443,
		@"type" : @{@"@type" : @"proxyTypeSocks5"}}};
	NSDictionary *sparseFlat = TGNetAddedProxyDict(sparse);
	TGTestExpectEqualInteger(&outcome, [sparseFlat[@"id"] integerValue], 0,
			"a missing id on the added proxy must default to 0");
	TGTestExpectTrue(&outcome, ![sparseFlat[@"isEnabled"] boolValue],
			"a missing is_enabled on the added proxy must default to NO");
	TGTestExpectTrue(&outcome, [sparseFlat[@"comment"] isEqualToString:@""],
			"a missing comment on the added proxy must default to an empty string");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestAddedProxyDictReturnsNilForNonDictionaryInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGNetAddedProxyDict(nil) == nil,
			"a nil added-proxy payload must flatten to nil, not crash");
	TGTestExpectTrue(&outcome, TGNetAddedProxyDict((NSDictionary *)@17) == nil,
			"a non-dictionary added-proxy payload must flatten to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenNetworkTestProxyRoundTripsThroughBothDirectionsForEachKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flatMtproto = @{@"type" : @"mtproto", @"secret" : @"topsecret"};
	NSDictionary *mtprotoTypeObject = TGNetProxyTypeObject(flatMtproto);
	NSDictionary *mtprotoProxyObject = @{@"server" : @"a.example.com", @"port" : @443, @"type" : mtprotoTypeObject};
	NSDictionary *mtprotoRoundTrip = TGNetProxyDict(mtprotoProxyObject, nil);
	TGTestExpectTrue(&outcome, [mtprotoRoundTrip[@"type"] isEqualToString:@"mtproto"],
			"an mtproto flat dict sent through TGNetProxyTypeObject and back through TGNetProxyDict must still read as \"mtproto\"");
	TGTestExpectTrue(&outcome, [mtprotoRoundTrip[@"secret"] isEqualToString:@"topsecret"],
			"an mtproto secret must survive the round trip through both directions unchanged");

	NSDictionary *flatHttp = @{@"type" : @"http", @"username" : @"alice", @"password" : @"pw", @"httpOnly" : @YES};
	NSDictionary *httpTypeObject = TGNetProxyTypeObject(flatHttp);
	NSDictionary *httpProxyObject = @{@"server" : @"b.example.com", @"port" : @8080, @"type" : httpTypeObject};
	NSDictionary *httpRoundTrip = TGNetProxyDict(httpProxyObject, nil);
	TGTestExpectTrue(&outcome, [httpRoundTrip[@"type"] isEqualToString:@"http"],
			"an http flat dict sent through both directions must still read as \"http\"");
	TGTestExpectTrue(&outcome, [httpRoundTrip[@"username"] isEqualToString:@"alice"],
			"an http username must survive the round trip through both directions unchanged");
	TGTestExpectTrue(&outcome, [httpRoundTrip[@"httpOnly"] boolValue],
			"an http httpOnly flag must survive the round trip through both directions unchanged");

	NSDictionary *flatSocks5 = @{@"type" : @"socks5", @"username" : @"bob", @"password" : @"pw2"};
	NSDictionary *socks5TypeObject = TGNetProxyTypeObject(flatSocks5);
	NSDictionary *socks5ProxyObject = @{@"server" : @"c.example.com", @"port" : @1080, @"type" : socks5TypeObject};
	NSDictionary *socks5RoundTrip = TGNetProxyDict(socks5ProxyObject, nil);
	TGTestExpectTrue(&outcome, [socks5RoundTrip[@"type"] isEqualToString:@"socks5"],
			"a socks5 flat dict sent through both directions must still read as \"socks5\"");
	TGTestExpectTrue(&outcome, [socks5RoundTrip[@"username"] isEqualToString:@"bob"],
			"a socks5 username must survive the round trip through both directions unchanged");

	return outcome;
}

