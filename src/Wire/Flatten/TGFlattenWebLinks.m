#import "TGFlattenWebLinks.h"
#import "TGStringTruncation.h"
#import "TGFlattenValues.h"
#import "TDPageBlock.h"
#import "TDRichText.h"

static NSString *TGWLString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSNumber *TGWLNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : @(0);
}

static NSNumber *TGWLBool(id value) {
	return @(TGFlattenBool(TGWLNumber(value)));
}

static NSDictionary *TGWLDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray *TGWLArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

static NSString *TGWLKind(id typeName, NSString *prefix) {
	NSString *name = TGWLString(typeName);
	if (TGFlattenLength(prefix) && TGFlattenLength(name) > TGFlattenLength(prefix) &&
		[name hasPrefix:prefix])
		name = [name substringFromIndex:TGFlattenLength(prefix)];
	if (TGFlattenLength(name) == 0)
		return @"unsupported";
	return TGStringWithFirstCharacterLowercased(name);
}

static void TGWLSetString(NSMutableDictionary *out, NSString *key, id raw) {
	if ([raw isKindOfClass:NSString.class] && [raw length])
		out[key] = raw;
}

static NSNumber *TGWLFileId(id file) {
	NSDictionary *f = TGWLDict(file);
	id fileId = TGFlattenDictOf(f)[@"id"];
	return [fileId isKindOfClass:NSNumber.class] ? fileId : nil;
}

static NSDictionary *TGWLBiggestSize(id photo) {
	NSArray *sizes = TGWLArray(TGFlattenDictOf(TGWLDict(photo))[@"sizes"]);
	if (![TGFlattenCollectionOf(sizes) count])
		return nil;
	NSDictionary *best = nil;
	NSInteger bestArea = -1;
	for (id raw in TGFlattenCollectionOf(sizes)) {
		NSDictionary *size = TGWLDict(raw);
		if (!size)
			continue;
		NSInteger area = TGFlattenInteger(TGWLNumber(TGFlattenDictOf(size)[@"width"])) *
			TGFlattenInteger(TGWLNumber(TGFlattenDictOf(size)[@"height"]));
		if (area > bestArea) {
			bestArea = area;
			best = size;
		}
	}
	return best;
}

static void TGWLAddPhoto(NSMutableDictionary *out, id photo) {
	NSDictionary *size = TGWLBiggestSize(photo);
	if (!size)
		return;
	NSNumber *fileId = TGWLFileId(TGFlattenDictOf(size)[@"photo"]);
	if (!fileId)
		return;
	out[@"photoFileId"] = fileId;
	out[@"width"] = TGWLNumber(TGFlattenDictOf(size)[@"width"]);
	out[@"height"] = TGWLNumber(TGFlattenDictOf(size)[@"height"]);
}

static void TGWLAddThumbnail(NSMutableDictionary *out, id thumbnail) {
	NSDictionary *thumb = TGWLDict(thumbnail);
	NSNumber *fileId = TGWLFileId(TGFlattenDictOf(thumb)[@"file"]);
	if (!fileId)
		return;
	out[@"photoFileId"] = fileId;
	if (!TGFlattenDictOf(out)[@"width"]) {
		out[@"width"] = TGWLNumber(TGFlattenDictOf(thumb)[@"width"]);
		out[@"height"] = TGWLNumber(TGFlattenDictOf(thumb)[@"height"]);
	}
}

#pragma mark - rich text

static void TGWLAppendRich(id node, NSMutableString *text, NSMutableArray *runs);

static void TGWLAppendRichList(id nodes, NSMutableString *text, NSMutableArray *runs) {
	for (id child in TGFlattenCollectionOf((TGWLArray(nodes) ?: @[])))
		TGWLAppendRich(child, text, runs);
}

static void TGWLAppendRich(id node, NSMutableString *text, NSMutableArray *runs) {
	NSDictionary *rich = TGWLDict(node);
	if (!rich)
		return;
	NSString *type = TGWLString(TGFlattenDictOf(rich)[@"@type"]);

	if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextPlain) {
		[text appendString:TGWLString(TGFlattenDictOf(rich)[@"text"])];
		return;
	}
	if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTexts) {
		TGWLAppendRichList(TGFlattenDictOf(rich)[@"texts"], text, runs);
		return;
	}
	if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextAnchor)
		return;
	if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextIcon)
		return;
	if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextMathematicalExpression) {
		[text appendString:TGWLString(TGFlattenDictOf(rich)[@"expression"])];
		return;
	}
	if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextCustomEmoji) {
		[text appendString:TGWLString(TGFlattenDictOf(rich)[@"alternative_text"])];
		return;
	}

	NSInteger start = TGFlattenLength(text);
	if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextDiff)
		TGWLAppendRich(TGFlattenDictOf(rich)[@"text"], text, runs);
	else if (TGFlattenDictOf(rich)[@"text"])
		TGWLAppendRich(TGFlattenDictOf(rich)[@"text"], text, runs);
	NSInteger length = TGFlattenLength(text) - start;
	if (length == 0)
		return;

	NSString *kind = TGWLKind(type, @"richText");
	NSMutableDictionary *run = [NSMutableDictionary dictionary];
	run[@"offset"] = @(start);
	run[@"length"] = @(length);
	run[@"kind"] = kind;
	run[@"tappable"] = @NO;
	if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextUrl ||
		TDRichTextKindForTypeName(type) == TDRichTextKindRichTextReferenceLink) {
		TGWLSetString(run, @"url", TGFlattenDictOf(rich)[@"url"]);
		run[@"tappable"] = @YES;
	} else if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextEmailAddress) {
		TGWLSetString(run, @"email", TGFlattenDictOf(rich)[@"email_address"]);
		run[@"tappable"] = @YES;
	} else if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextPhoneNumber) {
		TGWLSetString(run, @"phone", TGFlattenDictOf(rich)[@"phone_number"]);
		run[@"tappable"] = @YES;
	} else if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextAnchorLink) {
		TGWLSetString(run, @"anchor", TGFlattenDictOf(rich)[@"anchor_name"]);
		TGWLSetString(run, @"url", TGFlattenDictOf(rich)[@"url"]);
		run[@"tappable"] = @YES;
	} else if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextMention) {
		TGWLSetString(run, @"username", TGFlattenDictOf(rich)[@"username"]);
		run[@"tappable"] = @YES;
	} else if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextHashtag) {
		TGWLSetString(run, @"hashtag", TGFlattenDictOf(rich)[@"hashtag"]);
		run[@"tappable"] = @YES;
	} else if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextCashtag) {
		TGWLSetString(run, @"cashtag", TGFlattenDictOf(rich)[@"cashtag"]);
		run[@"tappable"] = @YES;
	} else if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextBankCardNumber) {
		TGWLSetString(run, @"bankCard", TGFlattenDictOf(rich)[@"bank_card_number"]);
		run[@"tappable"] = @YES;
	} else if (TDRichTextKindForTypeName(type) == TDRichTextKindRichTextMentionName) {
		run[@"userId"] = TGWLNumber(TGFlattenDictOf(rich)[@"user_id"]);
		run[@"tappable"] = @YES;
	}
	[runs addObject:run];
}

NSDictionary *TGWLRichPair(id node, NSString *textKey, NSString *runsKey) {
	NSMutableString *text = [NSMutableString string];
	NSMutableArray *runs = [NSMutableArray array];
	TGWLAppendRich(node, text, runs);
	if (TGFlattenLength(text) == 0 && [TGFlattenCollectionOf(runs) count] == 0)
		return nil;
	return @{textKey : [NSString stringWithString:text], runsKey : runs};
}

static void TGWLMergeRich(NSMutableDictionary *out, id node,
	NSString *textKey, NSString *runsKey) {
	NSDictionary *pair = TGWLRichPair(node, textKey, runsKey);
	if (pair)
		[out addEntriesFromDictionary:pair];
}

#pragma mark - page blocks

static NSDictionary *TGWLBlock(id rawBlock) {
	NSDictionary *block = TGWLDict(rawBlock);
	if (!block)
		return nil;
	NSString *type = TGWLString(TGFlattenDictOf(block)[@"@type"]);
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"kind"] = TGWLKind(type, @"pageBlock");

	TGWLMergeRich(out, TGFlattenDictOf(block)[@"title"], @"text", @"runs");
	TGWLMergeRich(out, TGFlattenDictOf(block)[@"subtitle"], @"text", @"runs");
	TGWLMergeRich(out, TGFlattenDictOf(block)[@"header"], @"text", @"runs");
	TGWLMergeRich(out, TGFlattenDictOf(block)[@"subheader"], @"text", @"runs");
	TGWLMergeRich(out, TGFlattenDictOf(block)[@"kicker"], @"text", @"runs");
	TGWLMergeRich(out, TGFlattenDictOf(block)[@"footer"], @"text", @"runs");
	TGWLMergeRich(out, TGFlattenDictOf(block)[@"author"], @"text", @"runs");
	if (TDPageBlockKindForTypeName(type) != TDPageBlockKindPageBlockTable)
		TGWLMergeRich(out, TGFlattenDictOf(block)[@"text"], @"text", @"runs");

	NSDictionary *caption = TGWLDict(TGFlattenDictOf(block)[@"caption"]);
	if (caption) {
		TGWLMergeRich(out, TGFlattenDictOf(caption)[@"text"], @"captionText", @"captionRuns");
		TGWLMergeRich(out, TGFlattenDictOf(caption)[@"credit"], @"creditText", @"creditRuns");
	}
	if (TGFlattenDictOf(block)[@"credit"])
		TGWLMergeRich(out, TGFlattenDictOf(block)[@"credit"], @"creditText", @"creditRuns");

	if (TGFlattenDictOf(block)[@"publish_date"])
		out[@"publishDate"] = TGWLNumber(TGFlattenDictOf(block)[@"publish_date"]);
	if (TGFlattenDictOf(block)[@"language"])
		TGWLSetString(out, @"language", TGFlattenDictOf(block)[@"language"]);
	if (TGFlattenDictOf(block)[@"name"])
		TGWLSetString(out, @"name", TGFlattenDictOf(block)[@"name"]);
	if (TGFlattenDictOf(block)[@"size"])
		out[@"size"] = TGWLNumber(TGFlattenDictOf(block)[@"size"]);

	if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockPhoto) {
		TGWLAddPhoto(out, TGFlattenDictOf(block)[@"photo"]);
		TGWLSetString(out, @"url", TGFlattenDictOf(block)[@"url"]);
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockAnimation ||
		TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockVideo) {
		NSDictionary *media = TGWLDict(TGFlattenDictOf(block)[@"animation"]) ?: TGWLDict(TGFlattenDictOf(block)[@"video"]);
		NSNumber *fileId = TGWLFileId(TGFlattenDictOf(media)[@"animation"]) ?: TGWLFileId(TGFlattenDictOf(media)[@"video"]);
		if (fileId)
			out[@"fileId"] = fileId;
		out[@"width"] = TGWLNumber(TGFlattenDictOf(media)[@"width"]);
		out[@"height"] = TGWLNumber(TGFlattenDictOf(media)[@"height"]);
		out[@"duration"] = TGWLNumber(TGFlattenDictOf(media)[@"duration"]);
		out[@"autoplay"] = TGWLBool(TGFlattenDictOf(block)[@"need_autoplay"]);
		out[@"looped"] = TGWLBool(TGFlattenDictOf(block)[@"is_looped"]);
		TGWLAddThumbnail(out, TGFlattenDictOf(media)[@"thumbnail"]);
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockAudio ||
		TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockVoiceNote) {
		NSDictionary *media = TGWLDict(TGFlattenDictOf(block)[@"audio"]) ?: TGWLDict(TGFlattenDictOf(block)[@"voice_note"]);
		NSNumber *fileId = TGWLFileId(TGFlattenDictOf(media)[@"audio"]) ?: TGWLFileId(TGFlattenDictOf(media)[@"voice"]);
		if (fileId)
			out[@"fileId"] = fileId;
		out[@"duration"] = TGWLNumber(TGFlattenDictOf(media)[@"duration"]);
		TGWLSetString(out, @"performer", TGFlattenDictOf(media)[@"performer"]);
		TGWLSetString(out, @"trackName", TGFlattenDictOf(media)[@"title"]);
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockCover) {
		NSDictionary *cover = TGWLBlock(TGFlattenDictOf(block)[@"cover"]);
		if (cover) {
			out[@"blocks"] = @[ cover ];
			NSMutableDictionary *hoisted = [cover mutableCopy];
			[hoisted removeObjectForKey:@"kind"];
			[out addEntriesFromDictionary:hoisted];
		}
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockEmbedded) {
		TGWLSetString(out, @"url", TGFlattenDictOf(block)[@"url"]);
		TGWLAddPhoto(out, TGFlattenDictOf(block)[@"poster_photo"]);
		out[@"width"] = TGWLNumber(TGFlattenDictOf(block)[@"width"]);
		out[@"height"] = TGWLNumber(TGFlattenDictOf(block)[@"height"]);
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockEmbeddedPost) {
		TGWLSetString(out, @"url", TGFlattenDictOf(block)[@"url"]);
		TGWLSetString(out, @"author", TGFlattenDictOf(block)[@"author"]);
		out[@"publishDate"] = TGWLNumber(TGFlattenDictOf(block)[@"date"]);
		TGWLAddPhoto(out, TGFlattenDictOf(block)[@"author_photo"]);
		out[@"blocks"] = TGWLBlocks(TGFlattenDictOf(block)[@"blocks"]);
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockCollage ||
		TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockSlideshow ||
		TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockBlockQuote) {
		out[@"blocks"] = TGWLBlocks(TGFlattenDictOf(block)[@"blocks"]);
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockDetails) {
		out[@"blocks"] = TGWLBlocks(TGFlattenDictOf(block)[@"blocks"]);
		out[@"isOpen"] = TGWLBool(TGFlattenDictOf(block)[@"is_open"]);
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockList) {
		NSMutableArray *items = [NSMutableArray array];
		for (id raw in TGFlattenCollectionOf((TGWLArray(TGFlattenDictOf(block)[@"items"]) ?: @[]))) {
			NSDictionary *item = TGWLDict(raw);
			if (!item)
				continue;
			[items addObject:@{
				@"label" : TGWLString(TGFlattenDictOf(item)[@"label"]),
				@"blocks" : TGWLBlocks(TGFlattenDictOf(item)[@"blocks"]),
			}];
		}
		out[@"items"] = items;
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockChatLink) {
		TGWLSetString(out, @"title", TGFlattenDictOf(block)[@"title"]);
		TGWLSetString(out, @"username", TGFlattenDictOf(block)[@"username"]);
		NSNumber *photoId = TGWLFileId(TGFlattenDictOf(TGWLDict(TGFlattenDictOf(block)[@"photo"]))[@"small"]);
		if (photoId)
			out[@"photoFileId"] = photoId;
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockTable) {
		TGWLMergeRich(out, TGFlattenDictOf(block)[@"caption"], @"captionText", @"captionRuns");
		out[@"isBordered"] = TGWLBool(TGFlattenDictOf(block)[@"is_bordered"]);
		out[@"isStriped"] = TGWLBool(TGFlattenDictOf(block)[@"is_striped"]);
		NSMutableArray *rows = [NSMutableArray array];
		for (id rawRow in TGFlattenCollectionOf((TGWLArray(TGFlattenDictOf(block)[@"cells"]) ?: @[]))) {
			NSMutableArray *row = [NSMutableArray array];
			for (id rawCell in TGFlattenCollectionOf((TGWLArray(rawRow) ?: @[]))) {
				NSDictionary *cell = TGWLDict(rawCell);
				if (!cell)
					continue;
				NSMutableDictionary *flat = [NSMutableDictionary dictionary];
				flat[@"text"] = @"";
				flat[@"runs"] = @[];
				TGWLMergeRich(flat, TGFlattenDictOf(cell)[@"text"], @"text", @"runs");
				flat[@"isHeader"] = TGWLBool(TGFlattenDictOf(cell)[@"is_header"]);
				flat[@"colspan"] = TGWLNumber(TGFlattenDictOf(cell)[@"colspan"]);
				flat[@"rowspan"] = TGWLNumber(TGFlattenDictOf(cell)[@"rowspan"]);
				flat[@"align"] = TGWLKind(TGFlattenDictOf(TGWLDict(TGFlattenDictOf(cell)[@"align"]))[@"@type"],
					@"pageBlockHorizontalAlignment");
				flat[@"valign"] = TGWLKind(TGFlattenDictOf(TGWLDict(TGFlattenDictOf(cell)[@"valign"]))[@"@type"],
					@"pageBlockVerticalAlignment");
				[row addObject:flat];
			}
			[rows addObject:row];
		}
		out[@"rows"] = rows;
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockRelatedArticles) {
		NSMutableArray *articles = [NSMutableArray array];
		for (id raw in TGFlattenCollectionOf((TGWLArray(TGFlattenDictOf(block)[@"articles"]) ?: @[]))) {
			NSDictionary *article = TGWLDict(raw);
			if (!article)
				continue;
			NSMutableDictionary *flat = [NSMutableDictionary dictionary];
			flat[@"url"] = TGWLString(TGFlattenDictOf(article)[@"url"]);
			flat[@"title"] = TGWLString(TGFlattenDictOf(article)[@"title"]);
			flat[@"description"] = TGWLString(TGFlattenDictOf(article)[@"description"]);
			flat[@"author"] = TGWLString(TGFlattenDictOf(article)[@"author"]);
			flat[@"publishDate"] = TGWLNumber(TGFlattenDictOf(article)[@"publish_date"]);
			TGWLAddPhoto(flat, TGFlattenDictOf(article)[@"photo"]);
			[articles addObject:flat];
		}
		out[@"articles"] = articles;
	} else if (TDPageBlockKindForTypeName(type) == TDPageBlockKindPageBlockMap) {
		NSDictionary *location = TGWLDict(TGFlattenDictOf(block)[@"location"]);
		out[@"latitude"] = TGWLNumber(TGFlattenDictOf(location)[@"latitude"]);
		out[@"longitude"] = TGWLNumber(TGFlattenDictOf(location)[@"longitude"]);
		out[@"zoom"] = TGWLNumber(TGFlattenDictOf(block)[@"zoom"]);
		out[@"width"] = TGWLNumber(TGFlattenDictOf(block)[@"width"]);
		out[@"height"] = TGWLNumber(TGFlattenDictOf(block)[@"height"]);
	}

	return out;
}

NSArray *TGWLBlocks(id rawBlocks) {
	NSMutableArray *out = [NSMutableArray array];
	for (id raw in TGFlattenCollectionOf((TGWLArray(rawBlocks) ?: @[]))) {
		NSDictionary *block = TGWLBlock(raw);
		if (block)
			[out addObject:block];
	}
	return out;
}
