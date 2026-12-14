#import "TGChatViewController.h"
#import "TGStringTruncation.h"
#import "TGChatViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGEmoji.h"
#import "TGClient.h"
#import "TGSnackbar.h"
#import "TDLib.h"
#import "TGBankCardService.h"
#import "TGFriendlyError.h"
#import "TGClient+MessageContent.h"

@implementation TGChatViewController (LinkHitTesting)

#pragma mark - a link under the finger

- (NSArray *)lineRangesOfText:(NSString *)text font:(UIFont *)font width:(CGFloat)width {
	NSMutableArray *lines = [NSMutableArray array];
	if (!text.length || !font || width < 1)
		return lines;

	NSInteger length = text.length;
	NSInteger lineStart = 0;
	NSInteger cursor = 0;
	NSInteger lastBreak = NSNotFound;
	NSCharacterSet *spaces = [NSCharacterSet whitespaceCharacterSet];

	while (cursor < length) {
		unichar c = [text characterAtIndex:cursor];
		if (c == '\n') {
			[lines addObject:[NSValue valueWithRange:
									 NSMakeRange(lineStart, cursor - lineStart)]];
			cursor++;
			lineStart = cursor;
			lastBreak = NSNotFound;
			continue;
		}
		if ([spaces characterIsMember:c])
			lastBreak = cursor;

		NSRange sofar = NSMakeRange(lineStart, cursor - lineStart + 1);
		CGFloat used = [[text substringWithRange:sofar] sizeWithFont:font].width;
		if (used > width && cursor > lineStart) {
			NSUInteger breakAt = (lastBreak != NSNotFound && lastBreak > lineStart)
				? lastBreak
				: cursor;
			[lines addObject:[NSValue valueWithRange:
									 NSMakeRange(lineStart, breakAt - lineStart)]];
			lineStart = (breakAt == lastBreak) ? breakAt + 1 : breakAt;
			cursor = lineStart;
			lastBreak = NSNotFound;
			continue;
		}
		cursor++;
	}
	if (lineStart <= length)
		[lines addObject:[NSValue valueWithRange:
								 NSMakeRange(lineStart, length - lineStart)]];
	return lines;
}

- (NSInteger)characterIndexInLabel:(UILabel *)label atPoint:(CGPoint)point {
	NSString *text = label.text;
	if (!text.length || label.hidden)
		return -1;
	if (!CGRectContainsPoint(CGRectInset(label.bounds, -4, -2), point))
		return -1;

	UIFont *font = label.font;
	CGFloat lineHeight = [@"Ag" sizeWithFont:font].height;
	if (lineHeight < 1)
		return -1;

	NSArray *lines = [self lineRangesOfText:text font:font
									  width:label.bounds.size.width];
	if (!lines.count)
		return -1;
	NSInteger index = (NSInteger)floor(MAX(0.0f, point.y) / lineHeight);
	if (index < 0 || index >= (NSInteger)lines.count)
		return -1;

	NSRange line = [[lines objectAtIndex:index] rangeValue];
	CGFloat x = 0;
	if (label.textAlignment != NSTextAlignmentLeft) {
		CGFloat lineW = [[text substringWithRange:line] sizeWithFont:font].width;
		CGFloat slack = MAX(0.0f, label.bounds.size.width - lineW);
		x = (label.textAlignment == NSTextAlignmentCenter) ? slack / 2 : slack;
	}
	CGFloat start = x;
	for (NSInteger i = 0; i < line.length; i++) {
		NSString *prefix = [text substringWithRange:
				NSMakeRange(line.location, i + 1)];
		CGFloat next = start + [prefix sizeWithFont:font].width;
		if (point.x >= x && point.x < next)
			return (NSInteger)(line.location + i);
		x = next;
	}
	return -1;
}

- (NSString *)urlInLabel:(UILabel *)label atPoint:(CGPoint)point {
	NSString *text = label.text;
	if (!text.length || label.hidden)
		return nil;
	if (TGEmojiTextNeedsSubstitution(text))
		return nil;
	if (text.length > 600)
		return nil;

	NSError *error = nil;
	NSDataDetector *detector = [NSDataDetector
		dataDetectorWithTypes:NSTextCheckingTypeLink
						error:&error];
	if (!detector)
		return nil;
	NSArray *matches = [detector matchesInString:text options:0
										   range:NSMakeRange(0, text.length)];
	if (!matches.count)
		return nil;

	NSInteger index = [self characterIndexInLabel:label atPoint:point];
	if (index < 0)
		return nil;
	for (NSTextCheckingResult *match in matches) {
		if (!NSLocationInRange((NSUInteger)index, match.range))
			continue;
		NSURL *found = match.URL;
		if (found)
			return found.absoluteString;
		return [text substringWithRange:match.range];
	}
	return nil;
}

- (void)showHeldLinkSheetFor:(NSString *)url {
	self.heldLinkURL = url;
	NSString *title = url;
	if (title.length > 60)
		title = [TGSafeSubstringToIndex(title, 57) stringByAppendingString:@"..."];
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_LinkDialogOpen() handler:^{
		[weakSelf runHeldLinkOption:TGStr_Conversation_LinkDialogOpen()];
	}]];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_GroupInfo_InviteLink_CopyLink() handler:^{
		[weakSelf runHeldLinkOption:TGStr_GroupInfo_InviteLink_CopyLink()];
	}]];
	if ([self readingListClass]) {
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_AddToReadingList() handler:^{
			[weakSelf runHeldLinkOption:TGStr_Conversation_AddToReadingList()];
		}]];
	}
	TGActionSheetAction *cancel = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel];
	cancel.handler = ^{
		weakSelf.heldLinkURL = nil;
	};
	[actions addObject:cancel];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:title actions:actions actionBlock:nil target:nil];
	[TGActionSheet presentRetainedSheet:sheet fromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (Class)readingListClass {
	return NSClassFromString(@"SSReadingList");
}

- (void)runHeldLinkOption:(NSString *)chosen {
	NSString *url = self.heldLinkURL;
	self.heldLinkURL = nil;
	if (!url.length)
		return;
	if ([chosen isEqualToString:TGStr_Conversation_LinkDialogOpen()]) {
		[self openLink:url];
		return;
	}
	if ([chosen isEqualToString:TGStr_GroupInfo_InviteLink_CopyLink()]) {
		[UIPasteboard generalPasteboard].string = url;
		return;
	}
	if (![chosen isEqualToString:TGStr_Conversation_AddToReadingList()])
		return;
	Class readingList = [self readingListClass];
	NSURL *target = [NSURL URLWithString:url];
	if (!readingList || !target)
		return;
	id list = [readingList defaultReadingList];
	if (![list respondsToSelector:
				@selector(addReadingListItemWithURL:title:previewText:error:)])
		return;
	[list addReadingListItemWithURL:target title:nil previewText:nil error:NULL];
}

- (void)followBankCardNumber:(NSString *)cardNumber {
	if (!cardNumber.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBankCardService bankCardInfoWithBankCardNumber:cardNumber completion:^(TDBankCardInfo *info, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
						   seconds:2
						  onCommit:nil];
			return;
		}
		NSMutableArray *actions = [NSMutableArray array];
		for (TDBankCardActionOpenUrl *action in info.actions) {
			if (action.text.length && action.url.length)
				[actions addObject:action];
		}
		[strongSelf showBankCardSheetForNumber:cardNumber title:info.title actions:actions];
	}];
}

- (void)showBankCardSheetForNumber:(NSString *)cardNumber
							 title:(NSString *)title
						   actions:(NSArray *)actions {
	self.bankCardNumber = cardNumber;
	self.bankCardActions = actions;
	__weak typeof(self) weakSelf = self;
	NSMutableArray *sheetActions = [NSMutableArray array];
	for (NSInteger i = 0; i < (NSInteger)actions.count; i++) {
		TDBankCardActionOpenUrl *action = [actions objectAtIndex:i];
		[sheetActions addObject:[TGActionSheetAction actionWithTitle:action.text handler:^{
			[weakSelf runBankCardOptionIndex:i];
		}]];
	}
	NSInteger copyIndex = (NSInteger)actions.count;
	[sheetActions addObject:[TGActionSheetAction actionWithTitle:TGStr_Chat_Context_Card_Copy() handler:^{
		[weakSelf runBankCardOptionIndex:copyIndex];
	}]];
	TGActionSheetAction *cancel = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel];
	cancel.handler = ^{
		weakSelf.bankCardNumber = nil;
		weakSelf.bankCardActions = nil;
	};
	[sheetActions addObject:cancel];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:(title.length ? title : nil) actions:sheetActions actionBlock:nil target:nil];
	[TGActionSheet presentRetainedSheet:sheet fromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)runBankCardOptionIndex:(NSInteger)index {
	NSArray *actions = self.bankCardActions;
	NSString *number = self.bankCardNumber;
	self.bankCardActions = nil;
	self.bankCardNumber = nil;
	if (index >= 0 && index < (NSInteger)actions.count) {
		NSString *url = ((TDBankCardActionOpenUrl *)actions[(NSUInteger)index]).url;
		if (url.length)
			[self openLink:url];
		return;
	}
	if (number.length) {
		[UIPasteboard generalPasteboard].string = number;
		[TGSnackbar showInView:self.view text:TGStr_Conversation_CardNumberCopied()
					   seconds:2
					  onCommit:nil];
	}
}

@end
