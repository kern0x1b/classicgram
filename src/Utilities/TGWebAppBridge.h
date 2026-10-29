#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGWebAppEventKind) {
	TGWebAppEventKindUnsupported = 0,
	TGWebAppEventKindReady,
	TGWebAppEventKindExpand,
	TGWebAppEventKindClose,
	TGWebAppEventKindOpenLink,
	TGWebAppEventKindOpenTgLink,
	TGWebAppEventKindSetupMainButton,
	TGWebAppEventKindSetupBackButton,
	TGWebAppEventKindRequestTheme,
	TGWebAppEventKindRequestViewport,
	TGWebAppEventKindCosmetic
};

@interface TGWebAppMainButton : NSObject

@property (nonatomic, readonly, assign) BOOL visible;
@property (nonatomic, readonly, assign) BOOL active;
@property (nonatomic, readonly, assign) BOOL progress;
@property (nonatomic, readonly, copy) NSString *text;
@property (nonatomic, readonly, strong) NSNumber *colour;
@property (nonatomic, readonly, strong) NSNumber *textColour;

+ (TGWebAppMainButton *)buttonFromPayload:(NSDictionary *)payload;

@end

@interface TGWebAppEvent : NSObject

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, assign) TGWebAppEventKind kind;
@property (nonatomic, readonly, strong) NSURL *link;
@property (nonatomic, readonly, strong) NSURL *telegramLink;
@property (nonatomic, readonly, strong) TGWebAppMainButton *mainButton;
@property (nonatomic, readonly, assign) BOOL backButtonVisible;

+ (TGWebAppEvent *)eventNamed:(NSString *)name payload:(NSDictionary *)payload;

@end

@interface TGWebAppBridge : NSObject

+ (NSString *)eventScheme;
+ (NSString *)injectedScript;
+ (TGWebAppEvent *)eventFromURL:(NSURL *)url;
+ (BOOL)mayLoadURL:(NSURL *)url;
+ (NSString *)receiveScriptForEvent:(NSString *)name payload:(NSDictionary *)payload;
+ (NSString *)viewportChangedScriptForHeight:(double)height;
+ (NSString *)themeChangedScriptForColours:(NSDictionary *)colours;

@end
