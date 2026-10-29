#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGWebAppBridgeAction) {
	TGWebAppBridgeActionUnsupported = 0,
	TGWebAppBridgeActionClose,
	TGWebAppBridgeActionOpenLink
};

@interface TGWebAppBridge : NSObject

+ (NSString *)eventScheme;
+ (NSString *)injectedScript;
+ (NSDictionary *)eventFromURL:(NSURL *)url;
+ (TGWebAppBridgeAction)actionForEvent:(NSDictionary *)event;
+ (NSURL *)linkURLForEvent:(NSDictionary *)event;
+ (BOOL)mayLoadURL:(NSURL *)url;

@end
