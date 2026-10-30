#import "TGScheduledMessagesDataSource.h"
#import "TGMessageModel.h"
#import "TGMessagePresentation.h"
#import "TGClient+Private.h"
#import "TGScheduledFooterText.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"

@implementation TGScheduledMessagesDataSource

+ (NSString *)identifierForMessage:(NSDictionary *)message {
	return [NSString stringWithFormat:@"scheduled.%lld", TGMessageModel(message).identifier];
}

- (NSString *)footerText {
	return TGScheduledFooterText(self.loaded, self.loadFailed, self.messages.count, self.remindersStyle);
}

- (NSString *)stampForMessage:(NSDictionary *)message {
	double when = [message[@"sendDate"] isKindOfClass:[NSNumber class]]
		? [message[@"sendDate"] doubleValue]
		: 0;
	if (when <= 0)
		return TGStr_ScheduledMessages_ScheduledOnline();
	return [TGDateUtils stringForFullDateAndTime:(int)when];
}

- (NSString *)previewForMessage:(NSDictionary *)message {
	if (self.previewOfMessage) {
		NSString *made = self.previewOfMessage(message);
		if (made.length)
			return made;
	}
	NSString *text = [TGMessagePresentation presentationOfFlat:message context:TGCurrentFlattenContext()].text;
	if (text.length)
		return text;
	return TGMessageModel(message).content.typeName ?: TGStr_Call_Message();
}

- (NSArray *)messageRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *message in self.messages) {
		[rows addObject:[[TGTableRow subtitleRowWithIdentifier:[TGScheduledMessagesDataSource identifierForMessage:message]
			title:[self stampForMessage:message]
			subtitle:[self previewForMessage:message]
			action:^{
				self.onSelect(message);
			}] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:2 disclosed:YES]];
	}
	return rows;
}

@end
