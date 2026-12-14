#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatStore.h"
#import "TGFolderChatPickerViewController.h"
#import "TGFolderChatPickerListBridge.h"
#import "TGFolderChatPickerFields.h"
#import "TDError.h"
#import "TGAlertView.h"
#import "TGChatListId.h"
#import "TGChatService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSettingsService.h"

static const NSInteger kTDErrorCodeNoMoreChats = 404;

@interface TGFolderChatPickerViewController () <TGFolderChatPickerListHandler>
@property (nonatomic, copy) NSString *titleText;
@property (nonatomic, strong) NSArray *fixedChats;
@property (nonatomic, copy) void (^completion)(NSArray *chatIds);
@property (nonatomic, strong) NSMutableSet *selection;
@property (nonatomic, assign) NSInteger limit;
@property (nonatomic, strong) NSMutableArray *pickerChats;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) NSInteger mainLimit;
@property (nonatomic, assign) NSInteger archiveLimit;
@property (nonatomic, assign) BOOL mainExhausted;
@property (nonatomic, assign) BOOL archiveExhausted;
@property (nonatomic, assign) BOOL loadMoreFailed;
@property (nonatomic, strong) TGFolderChatPickerListBridge *list;
@property (nonatomic, copy) void (^loadCompletion)(TGFolderChatPickerModels *container, NSError *error);
@end

@implementation TGFolderChatPickerViewController

- (instancetype)initWithTitle:(NSString *)title
					selection:(NSArray *)selectedChatIds
						limit:(NSInteger)limit
				   fixedChats:(NSArray *)fixedChats
				   completion:(void (^)(NSArray *chatIds))completion {
	TGFolderChatPickerListBridge *list = [[TGFolderChatPickerListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	self.titleText = title.length ? title : TGStr_GlobalAutodeleteSettings_ApplyChatsTitle();
	self.selection = [NSMutableSet setWithArray:selectedChatIds ?: @[]];
	self.limit = limit;
	self.fixedChats = fixedChats;
	self.completion = completion;
	self.pickerChats = [NSMutableArray array];
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGFolderChatPickerModels *container, NSError *error))completion {
	self.loadCompletion = completion;
	if (self.fixedChats) {
		self.mainExhausted = YES;
		self.archiveExhausted = YES;
		[self appendChats:self.fixedChats];
		[self finishLoad];
		return;
	}
	self.mainLimit = 200;
	self.archiveLimit = 100;
	[self refreshChats];
}

- (void)refreshChats {
	__weak typeof(self) weakSelf = self;
	[TGChatService chatsInList:TGChatListMain limit:self.mainLimit completion:^(NSArray *chats, TDError *error) {
		TGFolderChatPickerViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf finishLoad];
			return;
		}
		strongSelf.mainExhausted = (NSInteger)chats.count < strongSelf.mainLimit;
		[TGChatService chatsInList:TGChatListArchive limit:strongSelf.archiveLimit
							completion:^(NSArray *archived, TDError *archivedError) {
								TGFolderChatPickerViewController *innerSelf = weakSelf;
								if (!innerSelf)
									return;
								if (archivedError) {
									[innerSelf appendChats:chats];
									[innerSelf finishLoad];
									return;
								}
								innerSelf.archiveExhausted = (NSInteger)archived.count < innerSelf.archiveLimit;
								[innerSelf appendChats:chats];
								[innerSelf appendChats:archived];
								[innerSelf finishLoad];
							}];
	}];
}

- (void)appendChats:(NSArray *)chats {
	if (![chats isKindOfClass:[NSArray class]])
		return;
	NSMutableSet *seen = [NSMutableSet set];
	for (NSDictionary *row in self.pickerChats)
		[seen addObject:row[@"id"]];
	for (TDChat *chat in chats) {
		NSNumber *identifier = chat.identifier ? @(chat.identifier) : nil;
		if (!identifier || [seen containsObject:identifier])
			continue;
		[seen addObject:identifier];
		[self.pickerChats addObject:@{@"id" : identifier,
			@"title" : TGChatTitle(chat, [TGSettingsService savedMessagesChatId]) ?: @""}];
	}
}

- (void)finishLoad {
	self.loaded = YES;
	self.loadingMore = NO;
	self.list.models = [self.pickerChats copy];
	if (self.loadCompletion) {
		void (^completion)(TGFolderChatPickerModels *, NSError *) = self.loadCompletion;
		self.loadCompletion = nil;
		TGFolderChatPickerModels *container = [[TGFolderChatPickerModels alloc] init];
		container.models = self.pickerChats;
		completion(container, nil);
		return;
	}
	[self refreshScreen];
}

- (NSString *)pickerTitle {
	return self.titleText;
}

- (BOOL)isLoadingChats {
	return !self.loaded;
}

- (BOOL)hasMoreChats {
	return self.loaded && !self.fixedChats && !(self.mainExhausted && self.archiveExhausted);
}

- (void)loadMoreChats {
	if (!self.hasMoreChats || self.loadingMore)
		return;
	self.loadingMore = YES;
	self.loadMoreFailed = NO;
	dispatch_group_t group = dispatch_group_create();
	__block BOOL failed = NO;
	if (!self.mainExhausted) {
		self.mainLimit += 200;
		dispatch_group_enter(group);
		[TGChatService loadMoreChatsInList:TGChatListMain limit:200 completion:^(TDError *error) {
			if (error && error.code != kTDErrorCodeNoMoreChats)
				failed = YES;
			dispatch_group_leave(group);
		}];
	}
	if (!self.archiveExhausted) {
		self.archiveLimit += 100;
		dispatch_group_enter(group);
		[TGChatService loadMoreChatsInList:TGChatListArchive limit:100 completion:^(TDError *error) {
			if (error && error.code != kTDErrorCodeNoMoreChats)
				failed = YES;
			dispatch_group_leave(group);
		}];
	}
	__weak typeof(self) weakSelf = self;
	dispatch_group_notify(group, dispatch_get_main_queue(), ^{
		TGFolderChatPickerViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loadMoreFailed = failed;
		[strongSelf refreshScreen];
	});
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			[weakSelf refreshChats];
		});
}

- (void)retryLoadMore {
	[self loadMoreChats];
}

- (BOOL)loadMoreFailedNotice {
	return self.loadMoreFailed;
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	NSNumber *identifier = model[@"id"];
	return [identifier isKindOfClass:[NSNumber class]] && [self.selection containsObject:identifier];
}

- (void)selectModel:(NSDictionary *)model {
	NSNumber *identifier = model[@"id"];
	if (![identifier isKindOfClass:[NSNumber class]])
		return;
	[self toggleChatId:identifier];
}

- (void)toggleChatId:(NSNumber *)identifier {
	if (![self.selection containsObject:identifier] && self.limit > 0 && (NSInteger)self.selection.count >= self.limit) {
		TGAlertView *alert = [[TGAlertView alloc]
				initWithTitle:TGStr_Premium_Limits_ChatsPerFolder()
					  message:TGStr_Premium_MaxChatsInFolderFinalText([@(self.limit) stringValue])
			cancelButtonTitle:TGStr_Common_OK()
				okButtonTitle:nil
			  completionBlock:nil];
		[alert show];
		return;
	}
	if ([self.selection containsObject:identifier])
		[self.selection removeObject:identifier];
	else
		[self.selection addObject:identifier];
	[self refreshScreen];
}

- (void)finishPicking {
	NSMutableArray *ordered = [NSMutableArray array];
	for (NSDictionary *row in self.pickerChats) {
		NSNumber *identifier = row[@"id"];
		if ([self.selection containsObject:identifier])
			[ordered addObject:identifier];
	}
	for (NSNumber *identifier in self.selection) {
		if (![ordered containsObject:identifier])
			[ordered addObject:identifier];
	}
	if (self.completion)
		self.completion(ordered);
	[self.navigationController popViewControllerAnimated:YES];
}

@end
