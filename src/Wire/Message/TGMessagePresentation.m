#import "TGMessagePresentation.h"
#import "TGMessageModel.h"
#import "TDLib.h"
#import "TGStrings.h"

NSString *TGServiceCallTitle(TDMessageCall *call, BOOL mine) {
	TDCallDiscardReasonKind reason = call.discardReason.kind;
	BOOL video = call.isVideo;
	BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed;
	BOOL declined = reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;

	if (missed || declined)
		return mine ? (video ? TGStr_Notification_VideoCallCanceled()
							 : TGStr_Notification_CallCanceled())
					: (video ? TGStr_Notification_VideoCallMissed()
							 : TGStr_Notification_CallMissed());
	return mine ? (video ? TGStr_Notification_VideoCallOutgoing()
						 : TGStr_Notification_CallOutgoing())
				: (video ? TGStr_Notification_VideoCallIncoming()
						 : TGStr_Notification_CallIncoming());
}

NSString *TGServiceGroupCallTitle(TDMessageGroupCall *call, BOOL mine) {
	if (call.wasMissed)
		return mine ? TGStr_Chat_CallMessage_DeclinedGroupCall()
					: TGStr_Chat_CallMessage_MissedGroupCall();
	return mine ? TGStr_Chat_CallMessage_OutgoingGroupCall()
				: TGStr_Chat_CallMessage_IncomingGroupCall();
}

@implementation TGMessagePresentation

+ (nullable instancetype)presentationOfFlat:(nullable NSDictionary *)flat {
	return flat ? [[self alloc] initWithMessage:TGMessageModel(flat) flat:flat] : nil;
}

- (instancetype)initWithMessage:(TDMessage *)message flat:(NSDictionary *)flat {
	self = [super init];
	if (self) {
		_message = message;
		_flat = [flat copy];
	}
	return self;
}

- (BOOL)isEqual:(id)object {
	return [object isKindOfClass:TGMessagePresentation.class] && [self.flat isEqualToDictionary:[object flat]];
}

- (NSUInteger)hash {
	return self.flat.hash;
}

- (nullable NSString *)callTitle {
	TDMessageContent *content = self.message.content;
	if ([content isKindOfClass:TDMessageCall.class])
		return TGServiceCallTitle((TDMessageCall *)content, self.message.isOutgoing);
	if ([content isKindOfClass:TDMessageGroupCall.class])
		return TGServiceGroupCallTitle((TDMessageGroupCall *)content, self.message.isOutgoing);
	return nil;
}

- (NSInteger)callDuration {
	TDMessageContent *content = self.message.content;
	if ([content isKindOfClass:TDMessageCall.class]) {
		TDMessageCall *call = (TDMessageCall *)content;
		TDCallDiscardReasonKind reason = call.discardReason.kind;
		BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed ||
			reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;
		return missed ? 0 : call.duration;
	}
	if ([content isKindOfClass:TDMessageGroupCall.class]) {
		TDMessageGroupCall *call = (TDMessageGroupCall *)content;
		return call.wasMissed || call.isActive ? 0 : call.duration;
	}
	return 0;
}

@end
