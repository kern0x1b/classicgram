#import "TGMessageModel.h"
#import "TDLib.h"

NSString *const TGMessageModelKey = @"typedMessage";

TDMessage *TGMessageModel(id message) {
	if ([message isKindOfClass:TDMessage.class])
		return message;
	id model = [message isKindOfClass:NSDictionary.class] ? message[TGMessageModelKey] : nil;
	return [model isKindOfClass:TDMessage.class] ? model : nil;
}
