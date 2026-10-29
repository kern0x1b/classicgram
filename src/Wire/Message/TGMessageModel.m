#import "TGMessageModel.h"
#import "TDLib.h"

NSString *const TGMessageModelKey = @"typedMessage";

TDMessage *TGMessageModel(id message) {
	if ([message isKindOfClass:TDMessage.class])
		return message;
	id model = [message isKindOfClass:NSDictionary.class] ? message[TGMessageModelKey] : nil;
	return [model isKindOfClass:TDMessage.class] ? model : nil;
}

TDTextEntity *TGTypedEntityMake(NSInteger offset, NSInteger length, NSDictionary *typeJSON) {
	NSDictionary *json = @{@"@type" : @"textEntity", @"offset" : @((int32_t)offset),
		@"length" : @((int32_t)length), @"type" : typeJSON};
	return [TDTextEntity objectWithJSON:json];
}

NSDictionary *TGTextEntityTypeJSON(NSString *typeName, NSDictionary *fields) {
	NSMutableDictionary *json = [fields mutableCopy] ?: [NSMutableDictionary dictionary];
	json[@"@type"] = typeName;
	return json;
}

NSArray<TDTextEntity *> *TGTypedEntitiesFromWire(id raw) {
	if (![raw isKindOfClass:NSArray.class])
		return @[];
	NSMutableArray<TDTextEntity *> *out = [NSMutableArray array];
	for (id item in raw) {
		TDTextEntity *entity = [item isKindOfClass:NSDictionary.class] ? [TDTextEntity objectWithJSON:item] : nil;
		if (entity.type)
			[out addObject:entity];
	}
	return out;
}

NSArray<TDTextEntity *> *TGShiftedTypedEntities(NSArray<TDTextEntity *> *entities, NSInteger shift) {
	NSMutableArray<TDTextEntity *> *out = [NSMutableArray arrayWithCapacity:entities.count];
	for (TDTextEntity *entity in entities) {
		NSMutableDictionary *json = [entity.rawJSON mutableCopy];
		if (!json)
			continue;
		json[@"offset"] = @((int32_t)(entity.offset + shift));
		TDTextEntity *moved = [TDTextEntity objectWithJSON:json];
		if (moved)
			[out addObject:moved];
	}
	return out;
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
