#import "TGClient.h"

@class TDError;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGProxyListDidChangeNotification;

extern NSString *const TGConnectionStateDidChangeNotification;
extern NSString *const TGConnectionStateKey;
extern NSString *const TGConnectionStateTitleKey;

@interface TGClient (Network)

#pragma mark - proxy list

- (void)proxiesWithCompletion:(void (^ _Nullable)(NSArray *proxies))completion;

- (void)addProxy:(NSDictionary *)proxy
		  enable:(BOOL)enable
	  completion:(void (^ _Nullable)(NSDictionary *_Nullable added, NSString *_Nullable errorMessage))completion;

- (void)editProxy:(NSInteger)proxyId
			   to:(NSDictionary *)proxy
		   enable:(BOOL)enable
	   completion:(void (^ _Nullable)(NSDictionary *_Nullable edited, NSString *_Nullable errorMessage))completion;

- (void)enableProxy:(NSInteger)proxyId completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)disableProxyWithCompletion:(void (^ _Nullable)(BOOL ok))completion;

- (void)removeProxy:(NSInteger)proxyId completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)activeProxyWithCompletion:(void (^ _Nullable)(NSDictionary *proxy))completion;

- (void)activeProxyIdWithCompletion:(void (^ _Nullable)(NSInteger proxyId))completion;

- (void)setProxy:(NSInteger)proxyId
		 enabled:(BOOL)enabled
	  completion:(void (^ _Nullable)(BOOL ok))completion;

#pragma mark - proxy checks

- (void)pingProxy:(nullable NSDictionary *)proxy
	   completion:(void (^ _Nullable)(double seconds))completion;

- (void)pingAllProxiesWithCompletion:(void (^ _Nullable)(NSDictionary *secondsByProxyId))completion;

#pragma mark - proxy links

- (void)proxyLinkFor:(NSDictionary *)proxy
		  completion:(void (^ _Nullable)(NSString *link))completion;

- (void)proxyFromLink:(NSString *)link
		   completion:(void (^ _Nullable)(NSDictionary *proxy))completion;

#pragma mark - network type

- (void)setNetworkTypeKind:(NSString *)kind;

#pragma mark - data usage

- (void)resetNetworkStatisticsWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - auto-download

- (void)setAutoDownloadSettings:(NSDictionary *)settings
					networkKind:(NSString *)kind
					 completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)setDataSaverEnabled:(BOOL)enabled completion:(void (^ _Nullable)(BOOL ok))completion;

#pragma mark - diagnostics

- (void)optionNamed:(NSString *)name completion:(void (^ _Nullable)(id value))completion;

- (void)setOptionNamed:(NSString *)name
				 value:(id)value
			 isBoolean:(BOOL)isBoolean;

- (NSString *)connectionStateTitle;

- (NSString *)connectionStateTitleForState:(TGConnectionState)state;

- (void)beginBroadcastingConnectionState;

- (void)endBroadcastingConnectionState;

@end

NS_ASSUME_NONNULL_END
