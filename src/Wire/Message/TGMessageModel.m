#import "TGMessageModel.h"
#import "TDLib.h"

NSString *const TGMessageModelKey = @"typedMessage";

TDMessage *TGMessageModel(id message) {
	if ([message isKindOfClass:TDMessage.class])
		return message;
	id model = [message isKindOfClass:NSDictionary.class] ? message[TGMessageModelKey] : nil;
	return [model isKindOfClass:TDMessage.class] ? model : nil;
}

NSNumber *TGMessagePinnedTargetId(id message) {
	TDMessageContent *content = TGMessageModel(message).content;
	int64_t target = [content isKindOfClass:TDMessagePinMessage.class] ? ((TDMessagePinMessage *)content).messageId : 0;
	return target ? @(target) : nil;
}

static TDMessageChatSetBackground *TGMessageBackgroundChange(id message) {
	TDMessageContent *content = TGMessageModel(message).content;
	return [content isKindOfClass:TDMessageChatSetBackground.class] ? (TDMessageChatSetBackground *)content : nil;
}

NSNumber *TGMessageOldBackgroundId(id message) {
	int64_t old = TGMessageBackgroundChange(message).oldBackgroundMessageId;
	return old ? @(old) : nil;
}

NSNumber *TGMessageBackgroundId(id message) {
	TDBackground *background = TGMessageBackgroundChange(message).background.background;
	return background ? @(background.identifier) : nil;
}

BOOL TGMessageBackgroundOnlyForSelf(id message) {
	return TGMessageBackgroundChange(message).onlyForSelf;
}

NSString *TGMessageSuggestedPostPrice(id message) {
	TDSuggestedPostPrice *price = TGMessageModel(message).suggestedPostInfo.price;
	if (price.kind == TDSuggestedPostPriceKindSuggestedPostPriceStar)
		return [NSString stringWithFormat:@"%lld stars", ((TDSuggestedPostPriceStar *)price).starCount];
	if (price.kind == TDSuggestedPostPriceKindSuggestedPostPriceGram)
		return [NSString stringWithFormat:@"%.2f TON", ((TDSuggestedPostPriceGram *)price).gramCentCount / 100.0];
	return @"";
}

BOOL TGMessagePaidMediaUnlocked(id content) {
	if (![content isKindOfClass:TDMessagePaidMedia.class])
		return NO;
	for (TDPaidMedia *item in ((TDMessagePaidMedia *)content).media)
		if (item.kind != TDPaidMediaKindPaidMediaPreview)
			return YES;
	return NO;
}

int64_t TGMessageSenderUserId(id message) {
	TDMessageSender *sender = TGMessageModel(message).senderId;
	return [sender isKindOfClass:TDMessageSenderUser.class] ? ((TDMessageSenderUser *)sender).userId : 0;
}

int64_t TGMessageSenderChatId(id message) {
	TDMessageSender *sender = TGMessageModel(message).senderId;
	return [sender isKindOfClass:TDMessageSenderChat.class] ? ((TDMessageSenderChat *)sender).chatId : 0;
}

TDPoll *TGMessagePoll(id message) {
	TDMessageContent *content = TGMessageModel(message).content;
	return [content isKindOfClass:TDMessagePoll.class] ? ((TDMessagePoll *)content).poll : nil;
}
