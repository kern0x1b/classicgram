#import "TGChatMessageText.h"
#import "TGMessagePresentation.h"
#import "TDLib.h"
#import "TGMessageMedia.h"
#import "TGMessageModel.h"
#import "TGQuoteBodyText.h"
#import "TGClient+Private.h"
#import "TGChatViewControllerInternal.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGBurnLabelLine.h"
#import "TGDisappearingMedia.h"
#import "TGLiveLocationExpiry.h"
#import "TGDateUtils.h"
#import "TGImageRender.h"
#import "TGStrings.h"
#import "TGMessageLayoutBuilder.h"

NSString *TGQuoteKindLabel(TDMessageContentKind kind, NSDictionary *original) {
	if (kind == TDMessageContentKindMessagePhoto)
		return TGStr_Message_Photo();
	if (kind == TDMessageContentKindMessageVideo)
		return TGStr_Message_Video();
	if (kind == TDMessageContentKindMessageAnimation)
		return TGStr_Message_Animation();
	if (kind == TDMessageContentKindMessageVoiceNote)
		return TGStr_Message_Audio();
	if (kind == TDMessageContentKindMessageVideoNote)
		return TGStr_Message_VideoMessage();
	if (kind == TDMessageContentKindMessageContact)
		return TGStr_Message_Contact();
	if (kind == TDMessageContentKindMessagePoll)
		return TGStr_Watch_Message_Poll();
	if (kind == TDMessageContentKindMessageChecklist)
		return TGStr_Chat_Todo_Message_Title();
	if (kind == TDMessageContentKindMessageLocation)
		return TGStr_Message_Location();
	if (kind == TDMessageContentKindMessageLiveLocation)
		return TGStr_Message_LiveLocation();
	if (kind == TDMessageContentKindMessageVenue)
		return TGStr_Message_Location();
	if (kind == TDMessageContentKindMessageStory)
		return TGStr_Message_Story();
	if (kind == TDMessageContentKindMessageGame)
		return TGStr_Message_Game();
	if (kind == TDMessageContentKindMessageInvoice)
		return TGStr_Watch_Message_Invoice();
	if (kind == TDMessageContentKindMessageRichMessage) {
		NSString *title = TGRichMessageTitle(TGMessageModel(original).content);
		return title.length ? title : TGStr_Attachment_Article();
	}
	if (kind == TDMessageContentKindMessageExpiredPhoto || kind == TDMessageContentKindMessageExpiredVideo ||
		kind == TDMessageContentKindMessageExpiredVideoNote || kind == TDMessageContentKindMessageExpiredVoiceNote)
		return TGStr_Chat_ExpiredMediaQuoteLabel();
	if (kind == TDMessageContentKindMessageAudio) {
		TGMessageMedia *media = [TGMessageMedia mediaOf:TGMessageModel(original)];
		NSString *title = media.title;
		NSString *performer = media.performer;
		if (title.length && performer.length)
			return [NSString stringWithFormat:@"%@ — %@", performer, title];
		if (title.length)
			return title;
		return TGStr_RichTextPreview_Music();
	}
	if (kind == TDMessageContentKindMessageDocument) {
		NSString *name = [TGMessageMedia mediaOf:TGMessageModel(original)].fileName;
		return name.length ? name : TGStr_Message_File();
	}
	if (kind == TDMessageContentKindMessageSticker || kind == TDMessageContentKindMessageAnimatedEmoji) {
		NSString *text = [TGMessagePresentation presentationOfFlat:original context:TGCurrentFlattenContext()].text;
		return text.length
			? TGStr_Message_StickerText(text)
			: TGStr_Message_Sticker();
	}
	return nil;
}

NSString *TGQuoteAuthorText(TGMessagePresentation *m, NSDictionary *original) {
	if (original) {
		if (TGMessageModel(original).isOutgoing)
			return TGStr_DialogList_You();
		int64_t senderChatId = TGMessageSenderChatId(original);
		NSString *known = senderChatId != 0
			? [TGChatService cachedTitleForChatId:senderChatId]
			: [TGContactsService nameForUserId:TGMessageSenderUserId(original)];
		if (known.length)
			return known;
	}
	NSString *carried = m.replyAuthor;
	return carried.length ? carried : nil;
}

NSString *TGQuoteBodyTextFor(TGMessagePresentation *m, NSDictionary *original, BOOL missing) {
	if (![m.replyId isKindOfClass:NSNumber.class])
		return nil;
	return TGQuoteBodyText(m.replyText, [TGMessagePresentation presentationOfFlat:original context:TGCurrentFlattenContext()].text,
		missing);
}

NSString *TGQuoteDisplayText(TGMessagePresentation *m, NSDictionary *original, BOOL missing) {
	NSString *fragment = m.replyText;
	if (fragment.length)
		return TGFoldLineBreaks(fragment);

	if (original) {
		TGMessagePresentation *quote = [TGMessagePresentation presentationOfFlat:original context:TGCurrentFlattenContext()];
		NSString *caption = quote.captionText;
		if (caption.length)
			return TGFoldLineBreaks(caption);
		NSString *label = TGQuoteKindLabel(quote.kind, original);
		if (label.length)
			return label;
		NSString *text = quote.text;
		if (text.length)
			return TGFoldLineBreaks(text);
	}

	NSString *carried = m.replyKindLabel;
	if (carried.length)
		return carried;
	return TGQuoteBodyTextFor(m, original, missing);
}

BOOL TGMessageBurnsOnOpening(TGMessagePresentation *m) {
	if (m.message.selfDestructType.kind != TDMessageSelfDestructTypeKindMessageSelfDestructTypeImmediately && !TGMediaContentDisappears(m.message.content))
		return NO;
	TDMessageContentKind kind = m.kind;
	return kind == TDMessageContentKindMessagePhoto ||
		kind == TDMessageContentKindMessageVideo ||
		kind == TDMessageContentKindMessageVideoNote ||
		kind == TDMessageContentKindMessageVoiceNote;
}

NSString *TGBurnLabelText(TGMessagePresentation *m) {
	if (!TGMessageBurnsOnOpening(m))
		return nil;
	NSInteger timer = TGMessageDestructTimer(m);
	NSString *line = TGBurnLabelLineForKind(m.kind, m.message.isOutgoing, timer);

	NSString *caption = m.text;
	if (!caption.length)
		return line;
	return [NSString stringWithFormat:@"%@\n%@", line, caption];
}

NSString *TGLiveLocationLineText(TGMessagePresentation *m) {
	NSInteger period = m.livePeriod;
	if (period <= 0)
		return nil;
	NSTimeInterval expiresAt = m.liveExpiresAt;
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (TGLiveLocationHasExpired(period, expiresAt, now))
		return TGStr_Chat_LiveLocationEnded();

	NSTimeInterval since1970 = expiresAt + NSTimeIntervalSince1970;
	return TGStr_Chat_LiveLocationUntil([TGDateUtils stringForShortTime:(int)since1970]);
}

NSString *TGFactCheckText(TGMessagePresentation *m) {
	return m.factCheckText.length ? m.factCheckText : nil;
}

NSString *TGSuggestedPostLine(TGMessagePresentation *m) {
	TDSuggestedPostInfo *info = m.message.suggestedPostInfo;
	TDSuggestedPostStateKind state = info.state.kind;
	NSString *label = state == TDSuggestedPostStateKindSuggestedPostStatePending
		? TGStr_Chat_SuggestedPostAwaitingApproval()
		: state == TDSuggestedPostStateKindSuggestedPostStateApproved ? TGStr_Chat_SuggestedPostApproved()
		: state == TDSuggestedPostStateKindSuggestedPostStateDeclined ? TGStr_Chat_SuggestedPostDeclined()
																	  : nil;
	if (!label)
		return nil;

	NSString *price = TGMessageSuggestedPostPrice(m);
	NSMutableString *line = [label mutableCopy];
	if (price.length)
		[line appendFormat:@" - %@", price];

	if (info.sendDate > 0) {
		[line appendString:TGStr_Chat_SuggestedPostSendsFormat([TGDateUtils stringForDateAndTime:info.sendDate])];
	}
	return line;
}

NSString *TGAppendingFactCheck(NSString *base, TGMessagePresentation *m, NSRange *outRange) {
	NSString *factCheck = TGFactCheckText(m);
	if (!factCheck.length) {
		if (outRange)
			*outRange = NSMakeRange(NSNotFound, 0);
		return base;
	}
	NSString *separator = base.length ? @"\n\n" : @"";
	NSString *quoteBody = [NSString stringWithFormat:@"%@\n%@", TGStr_Message_FactCheck(), factCheck];
	if (outRange)
		*outRange = NSMakeRange(base.length + separator.length, quoteBody.length);
	if (!base.length)
		return quoteBody;
	return [NSString stringWithFormat:@"%@%@%@", base, separator, quoteBody];
}

NSString *TGAppendingSuggestedPost(NSString *base, TGMessagePresentation *m, NSRange *outRange) {
	NSString *line = TGSuggestedPostLine(m);
	if (!line.length) {
		if (outRange)
			*outRange = NSMakeRange(NSNotFound, 0);
		return base;
	}
	NSString *separator = base.length ? @"\n\n" : nil;
	if (outRange)
		*outRange = NSMakeRange(base.length + separator.length, line.length);
	if (!base.length)
		return line;
	return [NSString stringWithFormat:@"%@%@%@", base, separator, line];
}

UIImage *TGViewsEyeImage(UIColor *tint) {
	static NSMutableDictionary *cache = nil;
	if (!cache)
		cache = [NSMutableDictionary dictionary];

	const CGFloat w = kMessageLayoutViewsEyeWidth;
	const CGFloat h = kMessageLayoutViewsEyeHeight;
	CGFloat r = 0, g = 0, b = 0, a = 0;
	if (![tint respondsToSelector:@selector(getRed:green:blue:alpha:)] ||
		![tint getRed:&r green:&g blue:&b alpha:&a]) {
		r = g = b = 0.5f;
		a = 1.0f;
	}
	NSString *key = [NSString stringWithFormat:@"%.3f-%.3f-%.3f-%.3f", r, g, b, a];
	UIImage *cached = cache[key];
	if (cached)
		return cached;

	UIImage *eye = TGRenderImage(CGSizeMake(w, h), NO, 0.0f, ^{
		CGContextRef ctx = UIGraphicsGetCurrentContext();
		CGContextSetRGBStrokeColor(ctx, r, g, b, a);
		CGContextSetRGBFillColor(ctx, r, g, b, a);
		CGContextSetLineWidth(ctx, 1.0f);
		CGContextSetLineCap(ctx, kCGLineCapRound);

		CGContextMoveToPoint(ctx, 0.5f, h / 2);
		CGContextAddCurveToPoint(ctx, w * 0.3f, 0.5f, w * 0.7f, 0.5f, w - 0.5f, h / 2);
		CGContextAddCurveToPoint(ctx, w * 0.7f, h - 0.5f, w * 0.3f, h - 0.5f, 0.5f, h / 2);
		CGContextStrokePath(ctx);
		CGContextFillEllipseInRect(ctx, CGRectMake(w / 2 - 1.5f, h / 2 - 1.5f, 3, 3));
	});
	if (eye)
		cache[key] = eye;
	return eye;
}
