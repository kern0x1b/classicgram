#import "TGFlattenBots.h"
#import "TGFlattenValues.h"

static NSDictionary *TGFBDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray *TGFBArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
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

NSNumber *TGBFileIdOfPhoto(NSDictionary *photo) {
	NSArray *sizes = TGFBArray(TGFlattenDictOf(TGFBDict(photo))[@"sizes"]);
	NSDictionary *chosen = nil;
	for (id entry in TGFlattenCollectionOf(sizes)) {
		NSDictionary *size = TGFBDict(entry);
		if (size)
			chosen = size;
	}
	NSNumber *fileId = TGFlattenDictOf(TGFBDict(TGFlattenDictOf(chosen)[@"photo"]))[@"id"];
	return [fileId isKindOfClass:NSNumber.class] ? fileId : nil;
}

NSNumber *TGBFileIdOfThumbnail(NSDictionary *owner) {
	NSDictionary *thumb = TGFBDict(TGFlattenDictOf(TGFBDict(owner))[@"thumbnail"]);
	NSNumber *fileId = TGFlattenDictOf(TGFBDict(TGFlattenDictOf(thumb)[@"file"]))[@"id"];
	return [fileId isKindOfClass:NSNumber.class] ? fileId : nil;
}

NSNumber *TGBFileIdOfDocument(NSDictionary *owner, NSString *key) {
	NSNumber *fileId = TGFlattenDictOf(TGFBDict(TGFBDict(owner)[key]))[@"id"];
	return [fileId isKindOfClass:NSNumber.class] ? fileId : nil;
}
