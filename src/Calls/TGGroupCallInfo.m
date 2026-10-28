#import "TGGroupCallInfo.h"
#import "TDGroupCall.h"
#import "TDGroupCallRecentSpeaker.h"
#import "TDMessageSender.h"
#import "TDMessageSenderChat.h"
#import "TDMessageSenderUser.h"

@implementation TGGroupCallSpeaker

- (instancetype)initWithSenderId:(int64_t)senderId
						  isChat:(BOOL)isChat
							name:(NSString *)name
					  isSpeaking:(BOOL)isSpeaking {
	self = [super init];
	if (self) {
		_senderId = senderId;
		_isChat = isChat;
		_name = name;
		_isSpeaking = isSpeaking;
	}
	return self;
}

@end

@implementation TGGroupCallInfo

- (instancetype)initWithTitle:(NSString *)title
					 isActive:(BOOL)isActive
			 participantCount:(NSInteger)participantCount
			   recentSpeakers:(NSArray<TGGroupCallSpeaker *> *)recentSpeakers {
	self = [super init];
	if (self) {
		_title = title;
		_isActive = isActive;
		_participantCount = participantCount;
		_recentSpeakers = recentSpeakers;
	}
	return self;
}

+ (instancetype)infoForCall:(TDGroupCall *)call
		   userNameResolver:(NSString * _Nullable (^)(int64_t userId))userNameResolver
		  chatTitleResolver:(NSString * _Nullable (^)(int64_t chatId))chatTitleResolver {
	NSMutableArray *speakers = [NSMutableArray array];
	for (TDGroupCallRecentSpeaker *speaker in call.recentSpeakers) {
		TDMessageSender *sender = speaker.participantId;
		if (!sender)
			continue;
		if (sender.kind == TDMessageSenderKindMessageSenderChat) {
			int64_t chatId = ((TDMessageSenderChat *)sender).chatId;
			[speakers addObject:[[TGGroupCallSpeaker alloc] initWithSenderId:chatId
																	  isChat:YES
																		name:chatTitleResolver(chatId)
																  isSpeaking:speaker.isSpeaking]];
		} else if (sender.kind == TDMessageSenderKindMessageSenderUser) {
			int64_t userId = ((TDMessageSenderUser *)sender).userId;
			[speakers addObject:[[TGGroupCallSpeaker alloc] initWithSenderId:userId
																	  isChat:NO
																		name:userNameResolver(userId)
																  isSpeaking:speaker.isSpeaking]];
		}
	}
	return [[self alloc] initWithTitle:call.title
							  isActive:call.isActive
					  participantCount:call.participantCount
						recentSpeakers:speakers];
}

@end
