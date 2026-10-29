#import "tg_chat_rows_run.h"
#import <UIKit/UIKit.h>
#import "TDLib.h"
#import "TGMessageModel.h"
#import "TGMessageLayout.h"
#import "TGDisappearingMedia.h"

static NSDictionary<NSString *, NSArray<Class> *> *TGChatRowsFlatExpectations(void) {
	static NSDictionary *table = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		table = @{
			@"typedMessage": @[TDMessage.class, NSNull.class],
			@"sendErrorMessage": @[NSString.class],
			@"destructTimer": @[NSNumber.class],
			@"destructIn": @[NSNumber.class],
			@"destructAt": @[NSNumber.class],
			@"hasSpoiler": @[NSNumber.class],
			@"restrictionReason": @[NSString.class],
			@"captionAboveMedia": @[NSNumber.class],
			@"linkPreviewOptions": @[NSDictionary.class, NSNull.class],
			@"canRetry": @[NSNumber.class],
			@"needAnotherReplyQuote": @[NSNumber.class],
			@"needDropReply": @[NSNumber.class],
			@"requiredPaidMessageStarCount": @[NSNumber.class],
			@"canBeEdited": @[NSNumber.class],
			@"id": @[NSNumber.class],
			@"text": @[NSString.class],
			@"entities": @[NSArray.class],
			@"captionText": @[NSString.class],
			@"replyId": @[NSNumber.class, NSNull.class],
			@"replyChatId": @[NSNumber.class],
			@"replyText": @[NSString.class],
			@"replyEntities": @[NSArray.class],
			@"replyKindLabel": @[NSString.class],
			@"replyAuthor": @[NSString.class],
			@"replyIsFragment": @[NSNumber.class],
			@"forward": @[NSString.class],
			@"forwardUserId": @[NSNumber.class],
			@"forwardChatId": @[NSNumber.class],
			@"forwardMessageId": @[NSNumber.class],
			@"viaBotId": @[NSNumber.class],
			@"kind": @[NSString.class],
			@"giftCode": @[NSString.class],
			@"date": @[NSNumber.class],
			@"outgoing": @[NSNumber.class],
			@"photoId": @[NSNumber.class, NSNull.class],
			@"photoWidth": @[NSNumber.class, NSNull.class],
			@"photoHeight": @[NSNumber.class, NSNull.class],
			@"photoSizes": @[NSArray.class],
			@"minithumbnail": @[NSDictionary.class, NSNull.class],
			@"docId": @[NSNumber.class, NSNull.class],
			@"docName": @[NSString.class],
			@"stickerSetId": @[NSNumber.class],
			@"docMime": @[NSString.class],
			@"caption": @[NSString.class],
			@"docExtension": @[NSString.class],
			@"docSize": @[NSNumber.class],
			@"docDownloadedSize": @[NSNumber.class],
			@"docLocal": @[NSNumber.class],
			@"docDownloading": @[NSNumber.class],
			@"docPath": @[NSString.class],
			@"livePeriod": @[NSNumber.class],
			@"liveExpiresAt": @[NSNumber.class],
			@"audioTitle": @[NSString.class],
			@"audioPerformer": @[NSString.class],
			@"service": @[NSNumber.class],
			@"serviceNamesAuthor": @[NSNumber.class],
			@"serviceActor": @[NSString.class],
			@"albumId": @[NSString.class],
			@"reactionChips": @[NSArray.class],
			@"reactions": @[NSString.class],
			@"duration": @[NSNumber.class],
			@"waveform": @[NSData.class],
			@"transcript": @[NSDictionary.class, NSNull.class],
			@"channelPost": @[NSNumber.class],
			@"effectId": @[NSNumber.class, NSString.class],
			@"views": @[NSNumber.class],
			@"commentCount": @[NSNumber.class],
			@"commentReplierIds": @[NSArray.class],
			@"lat": @[NSNumber.class, NSNull.class],
			@"lon": @[NSNumber.class, NSNull.class],
			@"callTitle": @[NSString.class],
			@"callDuration": @[NSNumber.class],
			@"factCheckText": @[NSString.class],
			@"factCheckEntities": @[NSArray.class],
			@"invoicePaid": @[NSNumber.class],
			@"richMessageBlocks": @[NSArray.class],
			@"richMessageIsFull": @[NSNumber.class],
			@"richMessageIsRtl": @[NSNumber.class],
			@"richKicker": @[NSString.class],
			@"richTitle": @[NSString.class],
			@"richSubtitle": @[NSString.class],
			@"richSnippet": @[NSString.class],
			@"richCoverFileId": @[NSNumber.class, NSNull.class],
			@"richCoverW": @[NSNumber.class, NSNull.class],
			@"richCoverH": @[NSNumber.class, NSNull.class],
			@"checklistTitle": @[NSString.class],
			@"checklistTasks": @[NSArray.class],
			@"checklistCanAdd": @[NSNumber.class],
			@"checklistCanMark": @[NSNumber.class],
			@"checklistOthersCanAdd": @[NSNumber.class],
			@"checklistOthersCanMark": @[NSNumber.class],
			@"pollExplanationEntities": @[NSArray.class],
		};
	});
	return table;
}

static void TGChatRowsReadFlatValue(Class expected, id value) {
	if (expected == NSString.class || expected == NSData.class)
		(void)[value length];
	else if (expected == NSNumber.class)
		(void)[value doubleValue];
	else if (expected == NSArray.class || expected == NSDictionary.class)
		(void)[value count];
	else if (expected == TDMessage.class)
		(void)[(TDMessage *)value identifier];
}

void TGChatRowsCheckFlat(TGChatRowsRun *run, NSDictionary *flat) {
	NSDictionary *table = TGChatRowsFlatExpectations();
	NSArray *keys = [flat.allKeys sortedArrayUsingSelector:@selector(compare:)];
	for (NSString *key in keys) {
		id value = flat[key];
		NSArray<Class> *allowed = table[key];
		if (!allowed) {
			[run guardStage:@"flat" key:key work:^{
				(void)[value description];
			}];
			continue;
		}
		if ([value isKindOfClass:NSNull.class])
			continue;
		Class readAs = Nil;
		BOOL matches = NO;
		NSMutableArray *names = [NSMutableArray array];
		for (Class candidate in allowed) {
			[names addObject:NSStringFromClass(candidate)];
			if ([value isKindOfClass:candidate])
				matches = YES;
			if (!readAs && candidate != NSNull.class)
				readAs = candidate;
		}
		[run expect:matches stage:@"flat" key:key
			reason:[NSString stringWithFormat:@"expected %@, got %@", [names componentsJoinedByString:@" or "],
				NSStringFromClass([value class])]];
		Class reader = readAs;
		[run guardStage:@"flat" key:key work:^{
			TGChatRowsReadFlatValue(reader, value);
		}];
	}
}

static void TGChatRowsReadContent(TGChatRowsRun *run, TDMessage *message, NSString *label) {
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".content"] work:^{
		TDMessageContent *content = message.content;
		(void)[content isKindOfClass:TDMessageText.class];
		(void)TGMediaContentDisappears(content);
		(void)TGMessagePaidMediaUnlocked(content);
	}];
}

static void TGChatRowsReadTypedMessage(TGChatRowsRun *run, TDMessage *message, NSString *label) {
	if (!message)
		return;
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".senderId"] work:^{
		(void)[message.senderId isKindOfClass:TDMessageSenderUser.class];
	}];
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".interactionInfo"] work:^{
		(void)message.interactionInfo.replyInfo.replyCount;
		(void)message.interactionInfo.reactions.reactions.count;
		(void)message.interactionInfo.viewCount;
	}];
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".forwardInfo"] work:^{
		(void)[message.forwardInfo.origin isKindOfClass:TDMessageOrigin.class];
	}];
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".replyTo"] work:^{
		(void)[message.replyTo isKindOfClass:TDMessageReplyTo.class];
	}];
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".selfDestructType"] work:^{
		(void)message.selfDestructType.kind;
		(void)message.selfDestructIn;
	}];
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".schedulingState"] work:^{
		(void)[message.schedulingState isKindOfClass:TDMessageSchedulingState.class];
	}];
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".suggestedPostInfo"] work:^{
		(void)message.suggestedPostInfo.price;
		(void)message.isPaidStarSuggestedPost;
	}];
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".editDate"] work:^{
		(void)message.editDate;
	}];
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".factCheck"] work:^{
		(void)message.factCheck.text.text;
	}];
	[run guardStage:@"accessors" key:[label stringByAppendingString:@".importInfo"] work:^{
		(void)message.importInfo.senderName;
	}];
}

void TGChatRowsCheckTypedAccessors(TGChatRowsRun *run, NSDictionary *flat, TDMessage *typed) {
	TDMessage *fromFlat = TGMessageModel(flat);
	[run expect:fromFlat != nil stage:@"accessors" key:@"TGMessageModel(flat)" reason:@"flat has no typedMessage"];
	[run expect:fromFlat.identifier == typed.identifier stage:@"accessors"
		key:@"TGMessageModel(flat)" reason:@"typedMessage differs from the presentation message"];
	TGChatRowsReadTypedMessage(run, fromFlat, @"TGMessageModel(flat)");
	TGChatRowsReadTypedMessage(run, typed, @"presentation.message");
	TGChatRowsReadContent(run, fromFlat, @"TGMessageModel(flat)");
	[run guardStage:@"accessors" key:@"TGMessagePinnedTargetId" work:^{ (void)TGMessagePinnedTargetId(flat); }];
	[run guardStage:@"accessors" key:@"TGMessageOldBackgroundId" work:^{ (void)TGMessageOldBackgroundId(flat); }];
	[run guardStage:@"accessors" key:@"TGMessageBackgroundId" work:^{ (void)TGMessageBackgroundId(flat); }];
	[run guardStage:@"accessors" key:@"TGMessageBackgroundOnlyForSelf" work:^{ (void)TGMessageBackgroundOnlyForSelf(flat); }];
	[run guardStage:@"accessors" key:@"TGMessageSuggestedPostPrice" work:^{ (void)TGMessageSuggestedPostPrice(flat); }];
	[run guardStage:@"accessors" key:@"TGMessageSenderUserId" work:^{ (void)TGMessageSenderUserId(flat); }];
	[run guardStage:@"accessors" key:@"TGMessageSenderChatId" work:^{ (void)TGMessageSenderChatId(flat); }];
	[run guardStage:@"accessors" key:@"TGMessagePoll" work:^{ (void)TGMessagePoll(flat); }];
	[run guardStage:@"accessors" key:@"TGMessagePaidMediaUnlocked" work:^{
		(void)TGMessagePaidMediaUnlocked(TGMessageModel(flat).content);
	}];
}

#define TGChatRowsReadRect(run, layout, path) \
	[run guardStage:@"layout" key:@#path work:^{ (void)(CGRectGetMaxX(layout.path) + CGRectGetMaxY(layout.path)); }]

void TGChatRowsReadLayout(TGChatRowsRun *run, id layoutObject) {
	TGMessageLayout *layout = layoutObject;
	TGChatRowsReadRect(run, layout, row.bubble);
	TGChatRowsReadRect(run, layout, row.tail);
	TGChatRowsReadRect(run, layout, row.avatar);
	TGChatRowsReadRect(run, layout, row.platePlate);
	TGChatRowsReadRect(run, layout, row.plateTime);
	TGChatRowsReadRect(run, layout, row.plateViews);
	TGChatRowsReadRect(run, layout, row.plateEye);
	TGChatRowsReadRect(run, layout, row.plateTicks);
	TGChatRowsReadRect(run, layout, row.forwardJump);
	TGChatRowsReadRect(run, layout, row.selectionCheck);
	TGChatRowsReadRect(run, layout, row.replyArrow);
	TGChatRowsReadRect(run, layout, bubble.sender);
	TGChatRowsReadRect(run, layout, bubble.forward);
	TGChatRowsReadRect(run, layout, bubble.quoteBar);
	TGChatRowsReadRect(run, layout, bubble.quoteAuthor);
	TGChatRowsReadRect(run, layout, bubble.quoteText);
	TGChatRowsReadRect(run, layout, bubble.quoteThumb);
	TGChatRowsReadRect(run, layout, bubble.quoteTapTarget);
	TGChatRowsReadRect(run, layout, bubble.body);
	TGChatRowsReadRect(run, layout, bubble.picture);
	TGChatRowsReadRect(run, layout, bubble.album);
	TGChatRowsReadRect(run, layout, bubble.lottie);
	TGChatRowsReadRect(run, layout, bubble.roundRim);
	TGChatRowsReadRect(run, layout, bubble.roundBadge);
	TGChatRowsReadRect(run, layout, bubble.disc);
	TGChatRowsReadRect(run, layout, bubble.fileStatus);
	TGChatRowsReadRect(run, layout, bubble.waveform);
	TGChatRowsReadRect(run, layout, bubble.audioClock);
	TGChatRowsReadRect(run, layout, bubble.subtitle);
	TGChatRowsReadRect(run, layout, bubble.transcript);
	TGChatRowsReadRect(run, layout, bubble.mediaBadge);
	TGChatRowsReadRect(run, layout, bubble.preview);
	TGChatRowsReadRect(run, layout, bubble.signature);
	TGChatRowsReadRect(run, layout, bubble.reactions);
	TGChatRowsReadRect(run, layout, bubble.comments);
	[run guardStage:@"layout" key:@"parts" work:^{ (void)layout.parts; }];
	[run guardStage:@"layout" key:@"bubbleCornerRadius" work:^{ (void)layout.bubbleCornerRadius; }];
	[run guardStage:@"layout" key:@"bubbleBorderWidth" work:^{ (void)layout.bubbleBorderWidth; }];
	[run guardStage:@"layout" key:@"headerHeight" work:^{ (void)layout.headerHeight; }];
	[run guardStage:@"layout" key:@"messageHeight" work:^{ (void)layout.messageHeight; }];
	[run guardStage:@"layout" key:@"sitsOnWallpaper" work:^{ (void)layout.sitsOnWallpaper; }];
	[run guardStage:@"layout" key:@"outgoing" work:^{ (void)layout.outgoing; }];
	NSUInteger rows = layout.repeatedRowCount;
	[run expect:rows <= kMessageLayoutMaxRows stage:@"layout" key:@"repeatedRowCount" reason:@"more repeated rows than the layout can hold"];
	for (NSUInteger index = 0; index < rows && index < kMessageLayoutMaxRows; index++) {
		[run guardStage:@"layout" key:[NSString stringWithFormat:@"repeatedRowAtIndex(%lu)", (unsigned long)index] work:^{
			TGMessageLayoutRepeatedRow repeated = [layout repeatedRowAtIndex:index];
			(void)(CGRectGetMaxX(repeated.frame) + CGRectGetMaxY(repeated.frame));
			(void)repeated.kind;
		}];
	}
}
