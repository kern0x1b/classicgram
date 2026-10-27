#import "TGChatEventsSpamController.h"
#import "TGChatEventsSpamScreen.h"
#import "TGTableRow.h"
#import "TGChatEventsFields.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Messages.h"
#import "TGAlertView.h"
#import "TGDateUtils.h"

@interface TGChatEventsSpamController () <TGChatEventsSpamScreenSource>

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSArray *entries;
@property (nonatomic, strong) NSMutableArray *selection;
@property (nonatomic, assign) BOOL reporting;

@end

@implementation TGChatEventsSpamController

- (instancetype)initWithEntries:(NSArray *)entries chatId:(int64_t)chatId {
	__block __weak TGChatEventsSpamController *source = nil;
	self = [super initWithBuilder:^{ return TGChatEventsSpamScreenBuild(source); } style:TGChatEventsSpamScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	_entries = entries;
	_selection = [NSMutableArray array];
	return self;
}

- (BOOL)canReport {
	return self.selection.count != 0 && !self.reporting;
}

- (NSDictionary *)entryAtRow:(NSInteger)row {
	if (row < 0 || row >= (NSInteger)self.entries.count)
		return nil;
	NSDictionary *entry = self.entries[row];
	return [entry isKindOfClass:[NSDictionary class]] ? entry : nil;
}

- (NSNumber *)messageIdAtRow:(NSInteger)row {
	NSNumber *messageId = TGEventsNumber([self entryAtRow:row], @"messageId");
	return [messageId longLongValue] != 0 ? messageId : nil;
}

- (NSArray *)entryRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.entries.count; index++) {
		NSDictionary *entry = [self entryAtRow:index];
		NSString *name = TGEventsText(entry, @"name");
		NSString *summary = TGEventsText(entry, @"text");
		NSString *subtitle = [NSString stringWithFormat:@"%@ · %@",
			[TGDateUtils stringForShortTime:TGEventsInt(entry, @"date")],
			summary.length ? summary : TGStr_ChatEvents_MessageRemoved()];
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"entry.%ld", (long)index]
														  title:name.length ? name : TGStr_Premium_GiftedTitle_Someone()
													   subtitle:subtitle
														 action:nil];
		NSNumber *messageId = [self messageIdAtRow:index];
		if (messageId) {
			row = [[row tappedWith:^{ [weakSelf toggleMessage:messageId]; }] checkedWhen:[self.selection containsObject:messageId]];
		}
		[rows addObject:row];
	}
	return rows;
}

- (void)toggleMessage:(NSNumber *)messageId {
	if ([self.selection containsObject:messageId])
		[self.selection removeObject:messageId];
	else
		[self.selection addObject:messageId];
	[self refreshScreen];
}

- (void)showAlertWithMessage:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil message:message cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

- (void)reportPressed {
	if (!self.selection.count || self.chatId == 0)
		return;
	NSArray *messageIds = [NSArray arrayWithArray:self.selection];
	self.reporting = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client reportNotSpamMessages:messageIds
						   inChat:self.chatId
					   completion:^(NSArray *succeededMessageIds) {
						   __strong typeof(weakSelf) strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   strongSelf.reporting = NO;
						   if (succeededMessageIds.count) {
							   [strongSelf.selection removeObjectsInArray:succeededMessageIds];
							   if (strongSelf.completion)
								   strongSelf.completion(succeededMessageIds);
						   }
						   if (succeededMessageIds.count == messageIds.count) {
							   [strongSelf.navigationController popViewControllerAnimated:YES];
							   return;
						   }
						   [strongSelf refreshScreen];
						   [strongSelf showAlertWithMessage:
									succeededMessageIds.count
										? TGStr_ChatEvents_SomeDeletionsCouldNotBeReported()
										: TGStr_ChatEvents_DeletionsCouldNotBeReported()];
					   }];
}

@end
