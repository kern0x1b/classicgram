#import "TGClient+ChatState.h"
#import "TGClient+Calls.h"
#import "TGCall.h"
#import "TGCallProblem.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TDAcceptCall.h"
#import "TDCallDiscardReason.h"
#import "TDCallId.h"
#import "TDCallProblem.h"
#import "TDCallProtocol.h"
#import "TDCreateCall.h"
#import "TDDeleteAllCallMessages.h"
#import "TDDiscardCall.h"
#import "TDFoundMessages.h"
#import "TDInputCallDiscarded.h"
#import "TDMessage.h"
#import "TDMessageCall.h"
#import "TDMessageContent.h"
#import "TDMessageSender.h"
#import "TDMessageSenderUser.h"
#import "TDOk.h"
#import "TDSearchCallMessages.h"
#import "TDSendCallDebugInformation.h"
#import "TDSendCallRating.h"
#import "TDSendCallSignalingData.h"

static NSDictionary *TGCallsDictionary(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGCallsString(id value) {
	return [value isKindOfClass:NSString.class] ? value : nil;
}

static TDCallProtocol *TGCallProtocolObject(void) {
	return [[TDCallProtocol alloc] initWithUdpP2p:YES udpReflector:YES minLayer:65 maxLayer:[TGCall maxLayer] libraryVersions:[TGCall libraryVersions]];
}

@implementation TGClient (Calls)

#pragma mark - call history

- (NSDictionary *)tgcalls_rowForMessage:(TDMessage *)message {
	if (message.content.kind != TDMessageContentKindMessageCall)
		return nil;
	TDMessageCall *content = (TDMessageCall *)message.content;

	int64_t chatId = message.chatId;
	if (chatId <= 0)
		return nil;

	int64_t userId = chatId;
	BOOL outgoing = message.isOutgoing;
	if (!outgoing && message.senderId.kind == TDMessageSenderKindMessageSenderUser) {
		int64_t senderId = ((TDMessageSenderUser *)message.senderId).userId;
		if (senderId != 0)
			userId = senderId;
	}

	TDCallDiscardReasonKind reason = content.discardReason.kind;
	BOOL declined = reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;
	BOOL missed = declined || reason == TDCallDiscardReasonKindCallDiscardReasonMissed;

	NSString *name = [self nameForUserId:userId];
	if (!name.length)
		name = TGCallsString(TGCallsDictionary(self.chatsById[@(chatId)])[@"title"]);

	return [NSDictionary dictionaryWithObjectsAndKeys:
			@(message.identifier), @"messageId",
		@(chatId), @"chatId",
		@(userId), @"userId",
		name ?: @"", @"name",
		@(message.date), @"date",
		@(outgoing), @"outgoing",
		@(content.isVideo), @"video",
		@(missed), @"missed",
		@(declined), @"declined",
		@(content.duration), @"duration",
		nil];
}

- (void)callHistoryOnlyMissed:(BOOL)onlyMissed
					   offset:(NSString *)offset
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray *, NSString *, BOOL))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDSearchCallMessages alloc] initWithOffset:offset limit:(int32_t)limit onlyMissed:onlyMissed]
		typedCompletion:^(TDFoundMessages *found, TDError *error) {
			if (!completion)
				return;
			TGClient *strongSelf = weakSelf;
			if (!strongSelf || error) {
				completion(nil, nil, YES);
				return;
			}
			NSMutableArray *rows = [NSMutableArray array];
			for (TDMessage *message in found.messages) {
				NSDictionary *row = [strongSelf tgcalls_rowForMessage:message];
				if (row)
					[rows addObject:row];
			}
			completion(rows, found.nextOffset, NO);
		}];
}

- (void)clearCallHistoryForEveryone:(BOOL)forEveryone
						 completion:(void (^)(TDError *error))completion {
	[self sendFunction:[[TDDeleteAllCallMessages alloc] initWithRevoke:forEveryone]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - after a call: rating

- (void)rateCallId:(int32_t)callId
			rating:(NSInteger)rating
		   comment:(NSString *)comment
		  problems:(NSArray *)problems
		completion:(void (^)(TDError *error))completion {
	NSMutableArray *encoded = [NSMutableArray array];
	for (NSString *name in problems) {
		TDCallProblem *problem = TGCallProblemForName(name);
		if (problem)
			[encoded addObject:problem];
	}
	NSInteger clamped = rating < 1 ? 1 : (rating > 5 ? 5 : rating);

	[self sendFunction:[[TDSendCallRating alloc] initWithCallId:[[TDInputCallDiscarded alloc] initWithCallId:callId]
														 rating:(int32_t)clamped
														comment:comment
													   problems:encoded]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)sendCallDebugInformation:(NSString *)information
					   forCallId:(int32_t)callId
					  completion:(void (^)(TDError *error))completion {
	[self sendFunction:[[TDSendCallDebugInformation alloc] initWithCallId:[[TDInputCallDiscarded alloc] initWithCallId:callId]
														 debugInformation:information]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - placing and ending a call

- (void)createCallToUserId:(int64_t)userId
					  video:(BOOL)video
				 completion:(void (^)(int32_t callId, TDError *error))completion {
	[self sendFunction:[[TDCreateCall alloc] initWithUserId:userId protocol:TGCallProtocolObject() isVideo:video]
		typedCompletion:^(TDCallId *result, TDError *error) {
			if (completion)
				completion(result.identifier, error);
		}];
}

- (void)acceptCallId:(int32_t)callId {
	[self sendFunction:[[TDAcceptCall alloc] initWithCallId:callId protocol:TGCallProtocolObject()]
		typedCompletion:nil];
}

- (void)discardCallId:(int32_t)callId
			 duration:(NSInteger)duration
				video:(BOOL)video
	   isDisconnected:(BOOL)isDisconnected
		 connectionId:(int64_t)connectionId {
	[self sendFunction:[[TDDiscardCall alloc] initWithCallId:callId
											 isDisconnected:isDisconnected
												 inviteLink:@""
												   duration:(int32_t)duration
													isVideo:video
											   connectionId:connectionId]
		typedCompletion:nil];
}

- (void)sendSignalingData:(NSData *)data forCallId:(int32_t)callId {
	if (!data.length)
		return;
	[self sendFunction:[[TDSendCallSignalingData alloc] initWithCallId:callId data:data]
		typedCompletion:nil];
}

@end
