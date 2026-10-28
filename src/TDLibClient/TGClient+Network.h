#import "TGClient.h"

@class TDAddedProxies;
@class TDAddedProxy;
@class TDError;
@class TDOptionValue;
@class TDProxy;
@class TDSeconds;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGProxyListDidChangeNotification;

extern NSString *const TGConnectionStateDidChangeNotification;
extern NSString *const TGConnectionStateKey;
extern NSString *const TGConnectionStateTitleKey;

@interface TGClient (Network)

#pragma mark - proxy list

- (void)proxiesWithCompletion:(void (^ _Nullable)(TDAddedProxies * _Nullable list, TDError * _Nullable error))completion;

- (void)addProxy:(TDProxy *)proxy
		  enable:(BOOL)enable
	  completion:(void (^ _Nullable)(TDAddedProxy * _Nullable added, TDError * _Nullable error))completion;

- (void)editProxy:(NSInteger)proxyId
			   to:(TDProxy *)proxy
		   enable:(BOOL)enable
	   completion:(void (^ _Nullable)(TDAddedProxy * _Nullable edited, TDError * _Nullable error))completion;

- (void)enableProxy:(NSInteger)proxyId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)disableProxyWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)removeProxy:(NSInteger)proxyId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)activeProxyWithCompletion:(void (^ _Nullable)(TDAddedProxy * _Nullable proxy, TDError * _Nullable error))completion;

#pragma mark - proxy checks

- (void)pingProxy:(nullable TDProxy *)proxy
	   completion:(void (^ _Nullable)(TDSeconds * _Nullable seconds, TDError * _Nullable error))completion;

- (void)pingAllProxies:(NSArray<TDAddedProxy *> *)proxies
			completion:(void (^ _Nullable)(NSDictionary<NSNumber *, TDSeconds *> *secondsByProxyId,
				NSDictionary<NSNumber *, TDError *> *errorsByProxyId))completion;

#pragma mark - proxy links

- (void)proxyLinkFor:(TDProxy *)proxy
		  completion:(void (^ _Nullable)(NSString * _Nullable link, TDError * _Nullable error))completion;

- (void)proxyFromLink:(NSString *)link
		   completion:(void (^ _Nullable)(TDProxy * _Nullable proxy, TDError * _Nullable error))completion;

#pragma mark - network type

- (void)setNetworkTypeKind:(NSString *)kind;

#pragma mark - data usage

- (void)resetNetworkStatisticsWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - auto-download

- (void)setDataSaverEnabled:(BOOL)enabled completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - diagnostics

- (void)optionNamed:(NSString *)name
		 completion:(void (^ _Nullable)(TDOptionValue * _Nullable value, TDError * _Nullable error))completion;

- (void)setOptionNamed:(NSString *)name value:(TDOptionValue *)value;

- (NSString *)connectionStateTitle;

- (NSString *)connectionStateTitleForState:(TGConnectionState)state;

- (void)beginBroadcastingConnectionState;

- (void)endBroadcastingConnectionState;

@end

NS_ASSUME_NONNULL_END
