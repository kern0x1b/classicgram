#import <Foundation/Foundation.h>

@class TDBasicGroupFullInfo;
@class TDChat;
@class TDSupergroup;
@class TDSupergroupFullInfo;

NS_ASSUME_NONNULL_BEGIN

@interface TGGroupInfo : NSObject

@property (nonatomic, strong, readonly) TDChat *chat;
@property (nonatomic, strong, readonly, nullable) TDSupergroup *supergroup;
@property (nonatomic, strong, readonly, nullable) TDSupergroupFullInfo *supergroupFullInfo;
@property (nonatomic, strong, readonly, nullable) TDBasicGroupFullInfo *basicGroupFullInfo;

- (instancetype)initWithChat:(TDChat *)chat
				  supergroup:(nullable TDSupergroup *)supergroup
		  supergroupFullInfo:(nullable TDSupergroupFullInfo *)supergroupFullInfo
		  basicGroupFullInfo:(nullable TDBasicGroupFullInfo *)basicGroupFullInfo NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
