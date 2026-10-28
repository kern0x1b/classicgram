#import "TGClient+Private.h"
#import "TGClient+Network.h"
#import "TGClient+TypedAnswer.h"
#import "TGFlattenNetwork.h"
#import "TGClient+Storage.h"
#import "TGAutoDownloadSettings.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDAddProxy.h"
#import "TDAddedProxies.h"
#import "TDAddedProxy.h"
#import "TDDisableProxy.h"
#import "TDEditProxy.h"
#import "TDEnableProxy.h"
#import "TDGetInternalLink.h"
#import "TDGetInternalLinkType.h"
#import "TDGetOption.h"
#import "TDGetProxies.h"
#import "TDHttpUrl.h"
#import "TDInternalLinkType.h"
#import "TDInternalLinkTypeProxy.h"
#import "TDNetworkType.h"
#import "TDOk.h"
#import "TDPingProxy.h"
#import "TDProxy.h"
#import "TDRemoveProxy.h"
#import "TDResetNetworkStatistics.h"
#import "TDSeconds.h"
#import "TDSetNetworkType.h"
#import "TDSetOption.h"

@interface TGClient (NetworkInternal)
- (void)tgNetworkConnectionStateTick:(NSTimer *)timer;
@end

NSString *const TGProxyListDidChangeNotification = @"TGProxyListDidChangeNotification";
NSString *const TGConnectionStateDidChangeNotification = @"TGConnectionStateDidChangeNotification";
NSString *const TGConnectionStateKey = @"state";
NSString *const TGConnectionStateTitleKey = @"title";

static NSInteger TGNetStateObservers = 0;
static NSTimer *TGNetStateTimer = nil;
static TGConnectionState TGNetLastState = TGConnectionStateUnknown;
static BOOL TGNetHasLastState = NO;

static void TGNetPostProxyListChanged(id client) {
	NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
	[centre postNotificationName:TGProxyListDidChangeNotification object:client];
}

static TDAnswerCompletion TGNetProxyAcknowledgement(TGClient *client, void (^completion)(TDError *error)) {
	return ^(id result, TDError *error) {
		if (!error)
			TGNetPostProxyListChanged(client);
		if (completion)
			completion(error);
	};
}

@implementation TGClient (Network)

#pragma mark - proxy list

- (void)proxiesWithCompletion:(void (^)(TDAddedProxies *, TDError *))completion {
	[self sendFunction:[[TDGetProxies alloc] init] typedCompletion:completion];
}

- (void)addProxy:(TDProxy *)proxy
		  enable:(BOOL)enable
	  completion:(void (^)(TDAddedProxy *, TDError *))completion {
	[self sendFunction:[[TDAddProxy alloc] initWithProxy:proxy enable:enable comment:@""]
		typedCompletion:^(TDAddedProxy *added, TDError *error) {
			if (!error)
				TGNetPostProxyListChanged(self);
			if (completion)
				completion(added, error);
		}];
}

- (void)editProxy:(NSInteger)proxyId
			   to:(TDProxy *)proxy
		   enable:(BOOL)enable
	   completion:(void (^)(TDAddedProxy *, TDError *))completion {
	[self sendFunction:[[TDEditProxy alloc] initWithProxyId:(int32_t)proxyId proxy:proxy enable:enable comment:@""]
		typedCompletion:^(TDAddedProxy *edited, TDError *error) {
			if (!error)
				TGNetPostProxyListChanged(self);
			if (completion)
				completion(edited, error);
		}];
}

- (void)enableProxy:(NSInteger)proxyId completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDEnableProxy alloc] initWithProxyId:(int32_t)proxyId]
		typedCompletion:TGNetProxyAcknowledgement(self, completion)];
}

- (void)disableProxyWithCompletion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDDisableProxy alloc] init] typedCompletion:TGNetProxyAcknowledgement(self, completion)];
}

- (void)removeProxy:(NSInteger)proxyId completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDRemoveProxy alloc] initWithProxyId:(int32_t)proxyId]
		typedCompletion:TGNetProxyAcknowledgement(self, completion)];
}

- (void)activeProxyWithCompletion:(void (^)(TDAddedProxy *, TDError *))completion {
	[self proxiesWithCompletion:^(TDAddedProxies *list, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		for (TDAddedProxy *proxy in list.proxies) {
			if (proxy.isEnabled) {
				completion(proxy, nil);
				return;
			}
		}
		completion(nil, nil);
	}];
}

#pragma mark - proxy checks

- (void)pingProxy:(TDProxy *)proxy completion:(void (^)(TDSeconds *, TDError *))completion {
	[self sendFunction:[[TDPingProxy alloc] initWithProxy:proxy] typedCompletion:completion];
}

- (void)pingAllProxies:(NSArray<TDAddedProxy *> *)proxies
			completion:(void (^)(NSDictionary<NSNumber *, TDSeconds *> *, NSDictionary<NSNumber *, TDError *> *))completion {
	NSMutableDictionary<NSNumber *, TDSeconds *> *seconds = [NSMutableDictionary dictionary];
	NSMutableDictionary<NSNumber *, TDError *> *errors = [NSMutableDictionary dictionary];
	if (!proxies.count) {
		if (completion)
			completion(seconds, errors);
		return;
	}
	__block NSUInteger remaining = proxies.count;
	__weak typeof(self) weakSelf = self;
	for (TDAddedProxy *added in proxies) {
		NSNumber *proxyId = @(added.identifier);
		[weakSelf pingProxy:added.proxy completion:^(TDSeconds *result, TDError *error) {
			if (result)
				seconds[proxyId] = result;
			if (error)
				errors[proxyId] = error;
			remaining--;
			if (remaining == 0 && completion)
				completion(seconds, errors);
		}];
	}
}

#pragma mark - proxy links

- (void)proxyLinkFor:(TDProxy *)proxy completion:(void (^)(NSString *, TDError *))completion {
	[self sendFunction:[[TDGetInternalLink alloc] initWithType:[[TDInternalLinkTypeProxy alloc] initWithProxy:proxy]
														isHttp:YES]
		typedCompletion:^(TDHttpUrl *link, TDError *error) {
			if (completion)
				completion(link.url, error);
		}];
}

- (void)proxyFromLink:(NSString *)link completion:(void (^)(TDProxy *, TDError *))completion {
	[self sendFunction:[[TDGetInternalLinkType alloc] initWithLink:link]
		typedCompletion:^(TDInternalLinkType *type, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (type.kind != TDInternalLinkTypeKindInternalLinkTypeProxy) {
				completion(nil, nil);
				return;
			}
			completion(((TDInternalLinkTypeProxy *)type).proxy, nil);
		}];
}

#pragma mark - network type

- (void)setNetworkTypeKind:(NSString *)kind {
	[self sendFunction:[[TDSetNetworkType alloc] initWithType:TGNetworkTypeForKind(kind)] typedCompletion:nil];
}

#pragma mark - data usage

- (void)resetNetworkStatisticsWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDResetNetworkStatistics alloc] init]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - auto-download

- (void)setDataSaverEnabled:(BOOL)enabled completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	NSArray<TDNetworkType *> *networks = @[
		TGAutoDownloadNetworkTypeNamed(@"mobile"),
		TGAutoDownloadNetworkTypeNamed(@"roaming"),
		TGAutoDownloadNetworkTypeNamed(@"wifi"),
		TGAutoDownloadNetworkTypeNamed(@"other")
	];
	[self applyAutoDownloadPresetNamed:enabled ? @"low" : @"high" toNetworks:networks completion:completion];
}

#pragma mark - diagnostics

- (void)optionNamed:(NSString *)name completion:(void (^)(TDOptionValue *, TDError *))completion {
	[self sendFunction:[[TDGetOption alloc] initWithName:name] typedCompletion:completion];
}

- (void)setOptionNamed:(NSString *)name value:(TDOptionValue *)value {
	[self sendFunction:[[TDSetOption alloc] initWithName:name value:value] typedCompletion:nil];
}

- (NSString *)connectionStateTitle {
	switch (self.connectionState) {
		case TGConnectionStateWaitingForNetwork:
			return TGStr_State_WaitingForNetwork();
		case TGConnectionStateConnecting:
			return TGStr_State_Connecting();
		case TGConnectionStateConnectingToProxy:
			return TGStr_State_ConnectingToProxy();
		case TGConnectionStateUpdating:
			return TGStr_State_Updating();
		default:
			return nil;
	}
}

- (NSString *)connectionStateTitleForState:(TGConnectionState)state {
	switch (state) {
		case TGConnectionStateWaitingForNetwork:
			return TGStr_State_WaitingForNetwork();
		case TGConnectionStateConnecting:
			return TGStr_State_Connecting();
		case TGConnectionStateConnectingToProxy:
			return TGStr_State_ConnectingToProxy();
		case TGConnectionStateUpdating:
			return TGStr_State_Updating();
		default:
			return nil;
	}
}

- (void)tgNetworkConnectionStateTick:(NSTimer *)timer {
	TGConnectionState state = self.connectionState;
	if (TGNetHasLastState && state == TGNetLastState)
		return;
	TGNetHasLastState = YES;
	TGNetLastState = state;
	NSMutableDictionary *info = [NSMutableDictionary dictionary];
	[info setObject:[NSNumber numberWithInteger:(NSInteger)state] forKey:TGConnectionStateKey];
	NSString *title = [self connectionStateTitleForState:state];
	if (title)
		[info setObject:title forKey:TGConnectionStateTitleKey];
	NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
	[centre postNotificationName:TGConnectionStateDidChangeNotification
						  object:self
						userInfo:info];
}

- (void)beginBroadcastingConnectionState {
	TGNetStateObservers++;
	if (TGNetStateTimer)
		return;
	TGNetHasLastState = NO;
	TGNetStateTimer = [NSTimer scheduledTimerWithTimeInterval:0.5
													   target:self
													 selector:@selector(tgNetworkConnectionStateTick:)
													 userInfo:nil
													  repeats:YES];
	[self tgNetworkConnectionStateTick:nil];
}

- (void)endBroadcastingConnectionState {
	if (TGNetStateObservers > 0)
		TGNetStateObservers--;
	if (TGNetStateObservers > 0)
		return;
	[TGNetStateTimer invalidate];
	TGNetStateTimer = nil;
	TGNetHasLastState = NO;
}

@end
