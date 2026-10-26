#import "TGMediaPreviewName.h"
#import "TDMessageContent.h"
#import "TGFlattenValues.h"

static NSString *TGMediaPreviewString(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : nil;
}

NSString *TGMediaPreviewName(NSDictionary *content) {
	if (![content isKindOfClass:[NSDictionary class]])
		return nil;
	NSString *type = TGMediaPreviewString(TGFlattenDictOf(content)[@"@type"]);
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(type);
	switch (contentKind) {
		case TDMessageContentKindMessageDocument: {
			NSDictionary *document = TGFlattenDictOf(content)[@"document"];
			if (![document isKindOfClass:[NSDictionary class]])
				return nil;
			return TGMediaPreviewString(TGFlattenDictOf(document)[@"file_name"]);
		}
		case TDMessageContentKindMessageAudio: {
			NSDictionary *audio = TGFlattenDictOf(content)[@"audio"];
			if (![audio isKindOfClass:[NSDictionary class]])
				return nil;
			NSString *title = TGMediaPreviewString(TGFlattenDictOf(audio)[@"title"]);
			NSString *performer = TGMediaPreviewString(TGFlattenDictOf(audio)[@"performer"]);
			if (title && performer)
				return [NSString stringWithFormat:@"%@ — %@", title, performer];
			if (title)
				return title;
			if (performer)
				return performer;
			return TGMediaPreviewString(TGFlattenDictOf(audio)[@"file_name"]);
		}
		default:
			return nil;
	}
}
