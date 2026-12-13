#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDCallServer;

@interface TGCallRtcServer : NSObject

@property (nonatomic, readonly) NSInteger identifier;
@property (nonatomic, readonly, copy) NSString *host;
@property (nonatomic, readonly) NSInteger port;
@property (nonatomic, readonly, copy) NSString *login;
@property (nonatomic, readonly, copy) NSString *password;
@property (nonatomic, readonly) BOOL isTurn;
@property (nonatomic, readonly) BOOL isTcp;

- (instancetype)initWithIdentifier:(NSInteger)identifier
							  host:(NSString *)host
							  port:(NSInteger)port
							 login:(NSString *)login
						  password:(NSString *)password
							isTurn:(BOOL)isTurn
							 isTcp:(BOOL)isTcp;

+ (NSArray<TGCallRtcServer *> *)serversForCallServers:(NSArray<TDCallServer *> *)servers
											  version:(NSString *)version;

// What the calls engine supports, read from the engine library.
+ (NSArray *)libraryVersions;
+ (int32_t)maxLayer;

@end

NS_ASSUME_NONNULL_END
