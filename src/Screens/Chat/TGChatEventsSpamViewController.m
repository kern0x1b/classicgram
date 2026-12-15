#import "TGChatEventsSpamViewController.h"
#import "TGChatManagementService.h"
#import "TGChatEventsSpamListBridge.h"
#import "TGChatEventsSpamModels.h"
#import "TGChatEventsFields.h"
#import "TGAlertView.h"
#import "TGGroupService.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@interface TGChatEventsSpamViewController () <TGChatEventsSpamListHandler>

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSArray *entries;
@property (nonatomic, strong) NSMutableArray *selection;
@property (nonatomic, assign) BOOL reporting;
@property (nonatomic, strong) TGChatEventsSpamListBridge *list;

@end

@implementation TGChatEventsSpamViewController

- (instancetype)initWithEntries:(NSArray *)entries chatId:(int64_t)chatId {
	TGChatEventsSpamListBridge *list = [[TGChatEventsSpamListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_chatId = chatId;
	_entries = entries;
	_selection = [NSMutableArray array];
	return self;
}

- (NSNumber *)messageIdFromModel:(NSDictionary *)model {
	NSNumber *messageId = TGEventsNumber(model, @"messageId");
	return [messageId longLongValue] != 0 ? messageId : nil;
}

- (void)loadModelsWithCompletion:(void (^)(TGChatEventsSpamModels *container, NSError *error))completion {
	TGChatEventsSpamModels *container = [[TGChatEventsSpamModels alloc] init];
	container.models = self.entries;
	completion(container, nil);
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	NSNumber *messageId = [self messageIdFromModel:model];
	return messageId && [self.selection containsObject:messageId];
}

- (void)selectModel:(NSDictionary *)model {
	NSNumber *messageId = [self messageIdFromModel:model];
	if (!messageId)
		return;
	if ([self.selection containsObject:messageId])
		[self.selection removeObject:messageId];
	else
		[self.selection addObject:messageId];
	[self refreshScreen];
}

- (BOOL)canReport {
	return self.selection.count != 0 && !self.reporting;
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
	[TGChatManagementService reportNotSpamMessages:messageIds
						   inChat:self.chatId
					   completion:^(NSArray *succeededMessageIds, TDError *error) {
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
