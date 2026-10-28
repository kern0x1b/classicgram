#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDGroupCall;

@interface TGGroupCallSpeaker : NSObject

@property (nonatomic, readonly) int64_t senderId;
@property (nonatomic, readonly) BOOL isChat;
@property (nonatomic, readonly, nullable) NSString *name;
@property (nonatomic, readonly) BOOL isSpeaking;

- (instancetype)initWithSenderId:(int64_t)senderId
						  isChat:(BOOL)isChat
							name:(nullable NSString *)name
					  isSpeaking:(BOOL)isSpeaking;

@end

@interface TGGroupCallInfo : NSObject

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly) BOOL isActive;
@property (nonatomic, readonly) NSInteger participantCount;
@property (nonatomic, readonly, copy) NSArray<TGGroupCallSpeaker *> *recentSpeakers;

- (instancetype)initWithTitle:(NSString *)title
					 isActive:(BOOL)isActive
			 participantCount:(NSInteger)participantCount
			   recentSpeakers:(NSArray<TGGroupCallSpeaker *> *)recentSpeakers;

+ (instancetype)infoForCall:(TDGroupCall *)call
		   userNameResolver:(NSString * _Nullable (^)(int64_t userId))userNameResolver
		  chatTitleResolver:(NSString * _Nullable (^)(int64_t chatId))chatTitleResolver;

@end

NS_ASSUME_NONNULL_END
