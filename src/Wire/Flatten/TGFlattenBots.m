#import "TGFlattenBots.h"
#import "TGFlattenValues.h"

static NSDictionary *TGFBDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

NSDictionary *TGBMarkup(NSDictionary *message) {
	NSDictionary *m = TGFBDict(message);
	if (!m)
		return nil;
	NSDictionary *markup = TGFBDict(TGFlattenDictOf(m)[@"reply_markup"]);
	if (!markup)
		markup = TGFBDict(TGFlattenDictOf(m)[@"replyMarkup"]);
	return markup;
}
