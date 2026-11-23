#import "TGBubbleReuseIdentifier.h"

static NSString *const TGBubbleReuseKinds[] = {
	nil,
	@"messageRichMessage",
	@"messagePoll",
	@"messageChecklist",
	@"messageCall",
	@"messageGroupCall",
	@"messageDocument",
	@"messageAudio",
	@"messageContact",
	@"messageVideoNote",
	@"messageSticker",
	@"messageAnimatedEmoji",
	@"messageDice",
	@"messageVoiceNote",
	@"messageText",
	@"messagePhoto",
	@"messageVideo",
	@"messageAnimation",
	@"messageLocation",
	@"messageVenue",
	@"messageLiveLocation",
};

static const NSUInteger TGBubbleReuseKindCount = sizeof(TGBubbleReuseKinds) / sizeof(TGBubbleReuseKinds[0]);

static NSString *TGBubbleReuseIdentifierCompute(NSString *name,
	BOOL isAlbum,
	BOOL isService,
	BOOL isAnimatedSticker,
	BOOL rendersAsSticker,
	BOOL burnsOnOpening) {
	if (isAlbum)
		return @"TGBubbleCell.Album";
	if (isService)
		return @"TGBubbleCell.Service";
	if ([name isEqualToString:@"messageRichMessage"])
		return @"TGBubbleCell.RichMessage";
	if ([name isEqualToString:@"messagePoll"])
		return @"TGBubbleCell.Poll";
	if ([name isEqualToString:@"messageChecklist"])
		return @"TGBubbleCell.Checklist";
	if ([name isEqualToString:@"messageCall"] || [name isEqualToString:@"messageGroupCall"])
		return @"TGBubbleCell.Call";
	if ([name isEqualToString:@"messageDocument"] || [name isEqualToString:@"messageAudio"] ||
		[name isEqualToString:@"messageContact"])
		return @"TGBubbleCell.File";
	if ([name isEqualToString:@"messageVideoNote"])
		return burnsOnOpening ? @"TGBubbleCell.Text" : @"TGBubbleCell.VideoNote";
	if (isAnimatedSticker)
		return @"TGBubbleCell.AnimatedSticker";
	if ([name isEqualToString:@"messageSticker"])
		return @"TGBubbleCell.Sticker";
	if ([name isEqualToString:@"messageAnimatedEmoji"] || [name isEqualToString:@"messageDice"])
		return rendersAsSticker ? @"TGBubbleCell.Sticker" : @"TGBubbleCell.BareEmoji";
	if ([name isEqualToString:@"messageVoiceNote"])
		return @"TGBubbleCell.Voice";
	if ([name isEqualToString:@"messageText"])
		return @"TGBubbleCell.Text";
	if ([name isEqualToString:@"messagePhoto"] || [name isEqualToString:@"messageVideo"] ||
		[name isEqualToString:@"messageAnimation"])
		return burnsOnOpening ? @"TGBubbleCell.Text" : @"TGBubbleCell.Photo";
	if ([name isEqualToString:@"messageLocation"] || [name isEqualToString:@"messageVenue"] ||
		[name isEqualToString:@"messageLiveLocation"])
		return @"TGBubbleCell.Location";
	return @"TGBubbleCell.Text";
}

NSString *TGBubbleReuseIdentifierForKind(NSString *kind,
	BOOL isAlbum,
	BOOL isService,
	BOOL isAnimatedSticker,
	BOOL rendersAsSticker,
	BOOL burnsOnOpening) {
	static NSString *results[TGBubbleReuseKindCount][32];
	static NSDictionary<NSString *, NSNumber *> *indices;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		NSMutableDictionary<NSString *, NSNumber *> *byName = [[NSMutableDictionary alloc] init];
		for (NSUInteger i = 1; i < TGBubbleReuseKindCount; i++)
			byName[TGBubbleReuseKinds[i]] = @(i);
		indices = [byName copy];
		for (NSUInteger i = 0; i < TGBubbleReuseKindCount; i++) {
			for (NSUInteger flags = 0; flags < 32; flags++) {
				results[i][flags] = TGBubbleReuseIdentifierCompute(TGBubbleReuseKinds[i],
					(flags & 1) != 0,
					(flags & 2) != 0,
					(flags & 4) != 0,
					(flags & 8) != 0,
					(flags & 16) != 0);
			}
		}
	});

	NSUInteger index = 0;
	if (kind) {
		for (NSUInteger i = 1; i < TGBubbleReuseKindCount; i++) {
			if (TGBubbleReuseKinds[i] == kind) {
				index = i;
				break;
			}
		}
		if (index == 0)
			index = [indices[kind] unsignedIntegerValue];
	}

	NSUInteger flags = (isAlbum ? 1 : 0) | (isService ? 2 : 0) |
		(isAnimatedSticker ? 4 : 0) | (rendersAsSticker ? 8 : 0) |
		(burnsOnOpening ? 16 : 0);
	return results[index][flags];
}
