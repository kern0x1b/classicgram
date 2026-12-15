#import "TGChatRowText.h"
#import "TGDurationText.h"
#import "TGServiceLine.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TGMessagePresentation.h"
#import "TDLib.h"
#import "TGMessageMedia.h"
#import "TGByteFormat.h"

NSString *TGFormatByteCount(long long bytes) {
	if (bytes <= 0)
		return @"";
	return TGMediaFormatBytes(bytes);
}

TGFileStatusKind TGMediaStatusKindForMessage(TGMessagePresentation *m, NSDictionary *state) {
	if ([state[@"active"] boolValue] && ![state[@"local"] boolValue])
		return TGFileStatusKindProgress;
	if ([state[@"local"] boolValue] || ([m.message.content isKindOfClass:TDMessageVideo.class] && ((TDMessageVideo *)m.message.content).video.supportsStreaming))
		return TGFileStatusKindPlay;
	if ([state[@"size"] longLongValue] > 0)
		return TGFileStatusKindDownload;
	return TGFileStatusKindPlay;
}

NSString *TGMediaBadgeTextForMessage(TGMessagePresentation *m, NSDictionary *state) {
	TDMessageContentKind kind = m.kind;
	BOOL isGif = kind == TDMessageContentKindMessageAnimation;
	if (!isGif && kind != TDMessageContentKindMessageVideo)
		return nil;

	NSMutableArray *parts = [NSMutableArray array];
	if (isGif) {
		[parts addObject:TGStr_Message_Animation()];
	} else {
		NSInteger seconds = [TGMessageMedia mediaOf:m.message].duration;
		if (seconds > 0)
			[parts addObject:TGDurationText(seconds)];
	}

	if (![state[@"local"] boolValue]) {
		NSString *size = [state[@"active"] boolValue]
			? [NSString stringWithFormat:@"%@ / %@",
				  TGFormatByteCount([state[@"downloaded"] longLongValue]),
				  TGFormatByteCount([state[@"size"] longLongValue])]
			: TGFormatByteCount([state[@"size"] longLongValue]);
		if (size.length)
			[parts addObject:size];
	}

	if (!parts.count)
		return nil;
	return [parts componentsJoinedByString:@", "];
}

NSString *TGPinnedDescriptor(TGMessagePresentation *target) {
	NSString *descriptor = TGPinnedDescriptorForContentKind(target.message.content.kind);
	if (descriptor.length)
		return descriptor;

	NSString *text = target.text;
	if (!text.length)
		return TGStr_Chat_PinnedDescriptor_Message();
	NSString *body = [[text componentsSeparatedByCharactersInSet:
			[NSCharacterSet newlineCharacterSet]] componentsJoinedByString:@" "];
	body = [body stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceCharacterSet]];
	if (!body.length)
		return TGStr_Chat_PinnedDescriptor_Message();
	if (body.length > 14)
		body = [TGSafeSubstringToIndex(body, 14) stringByAppendingString:@"..."];
	return [NSString stringWithFormat:@"\"%@\"", body];
}

TGFileStatusKind TGFileStatusKindForState(NSDictionary *state, BOOL playable, BOOL playing) {
	if (playing)
		return TGFileStatusKindPause;
	if ([state[@"active"] boolValue] && ![state[@"local"] boolValue])
		return TGFileStatusKindProgress;
	if (playable)
		return TGFileStatusKindPlay;
	if ([state[@"local"] boolValue])
		return TGFileStatusKindFile;
	return TGFileStatusKindDownload;
}

NSString *TGClockText(NSInteger seconds) {
	return TGDurationText(seconds);
}
