#import <Foundation/Foundation.h>

@class TDChatAdministratorRights;
@class TDInternalLinkType;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGBotStartLinkKind) {
	TGBotStartLinkKindPrivate = 1,
	TGBotStartLinkKindGroup,
	TGBotStartLinkKindChannel,
};

@interface TGBotStartLink : NSObject

@property (nonatomic, readonly) TGBotStartLinkKind kind;
@property (nonatomic, readonly, copy, nullable) NSString *username;
@property (nonatomic, readonly, copy, nullable) NSString *parameter;
@property (nonatomic, readonly) BOOL autostart;
@property (nonatomic, readonly, strong, nullable) TDChatAdministratorRights *administratorRights;

+ (nullable instancetype)linkForType:(nullable TDInternalLinkType *)type;

@end

NS_ASSUME_NONNULL_END
