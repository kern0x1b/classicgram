#import "TGChatRowText.h"
#import "TGDurationText.h"
#import "TGServiceLine.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TGMessagePresentation.h"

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
