#import "TGStoryMessagePickerDataSource.h"
#import "TGMessagePresentation.h"
#import "TGTableRow.h"
#import "TGFlattenMessage.h"
#import "TGDateUtils.h"
#import "TGStrings.h"

@implementation TGStoryMessagePickerDataSource

- (BOOL)isLoading {
	return !self.loaded;
}

- (void)cancelPicker {
	if (self.onCancel)
		self.onCancel();
}

- (NSString *)previewForMessage:(TGMessagePresentation *)m {
	NSString *text = [m.flat[@"text"] isKindOfClass:NSString.class] ? m.flat[@"text"] : @"";
	if (text.length)
		return text;
	NSString *caption = [m.flat[@"captionText"] isKindOfClass:NSString.class] ? m.flat[@"captionText"] : @"";
	if (caption.length)
		return caption;

	NSString *kind = [m.flat[@"kind"] isKindOfClass:NSString.class] ? m.flat[@"kind"] : @"";
	if ([kind isEqualToString:@"messagePhoto"])
		return TGStr_Message_Photo();
	if ([kind isEqualToString:@"messageVideo"])
		return TGStr_Message_Video();
	if ([kind isEqualToString:@"messageAnimation"])
		return TGStr_Message_Animation();
	if ([kind isEqualToString:@"messageVideoNote"])
		return TGStr_Message_VideoMessage();
	if ([kind isEqualToString:@"messageVoiceNote"])
		return TGStr_Message_Audio();
	if ([kind isEqualToString:@"messageAudio"])
		return TGStr_SharedMedia_CategoryOther();
	if ([kind isEqualToString:@"messageDocument"])
		return TGStr_Message_File();
	if ([kind isEqualToString:@"messageLocation"])
		return TGStr_Map_Location();
	if ([kind isEqualToString:@"messageContact"])
		return TGStr_Attachment_Contact();
	if ([kind isEqualToString:@"messagePoll"])
		return TGStr_AttachmentMenu_Poll();
	return TGMessageKindLabel(kind) ?: @"";
}

- (NSString *)stampForMessage:(TGMessagePresentation *)m {
	double when = [m.flat[@"date"] isKindOfClass:NSNumber.class] ? [m.flat[@"date"] doubleValue] : 0;
	if (when <= 0)
		return @"";
	return [TGDateUtils stringForFullDateAndTime:(int)when];
}

- (NSArray *)messageRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		BOOL hasId = [m.flat[@"id"] isKindOfClass:NSNumber.class];
		int64_t messageId = hasId ? [m.flat[@"id"] longLongValue] : 0;
		NSString *identifier = [NSString stringWithFormat:@"storyPicker.%lu", (unsigned long)rows.count];
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
			title:[self previewForMessage:m]
			subtitle:[self stampForMessage:m]
			action:^{
				TGStoryMessagePickerDataSource *strongSelf = weakSelf;
				if (hasId && strongSelf.onPick)
					strongSelf.onPick(messageId);
			}];
		[rows addObject:[row wrappingTitleToLines:2]];
	}
	return rows;
}

@end
