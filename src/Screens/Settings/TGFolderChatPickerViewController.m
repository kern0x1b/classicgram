#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatStore.h"
#import "TGFolderChatPickerViewController.h"
#import "TDError.h"
#import "TGFolderChatPickerScreen.h"
#import "TGAlertView.h"
#import "TGClient+ChatList.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"

@interface TGFolderChatPickerViewController () <TGFolderChatPickerScreenSource>
@property (nonatomic, copy) NSString *pickerTitle;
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
@end

@implementation TGFolderChatPickerViewController

- (instancetype)initWithTitle:(NSString *)title
					selection:(NSArray *)selectedChatIds
						limit:(NSInteger)limit
				   fixedChats:(NSArray *)fixedChats
				   completion:(void (^)(NSArray *chatIds))completion {
	__block __weak TGFolderChatPickerViewController *source = nil;
	self = [super initWithBuilder:^{ return TGFolderChatPickerScreenBuild(source); } style:TGFolderChatPickerScreenStyle()];
	if (!self)
		return nil;
	source = self;
	self.pickerTitle = title.length ? title : TGStr_GlobalAutodeleteSettings_ApplyChatsTitle();
	self.selection = [NSMutableSet setWithArray:selectedChatIds ?: @[]];
	self.limit = limit;
	self.fixedChats = fixedChats;
	self.completion = completion;
	self.pickerChats = [NSMutableArray array];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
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
	[[TGClient shared] chatsInList:TGChatListMain limit:self.mainLimit completion:^(NSArray *chats, TDError *error) {
		TGFolderChatPickerViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf finishLoad];
			return;
		}
		strongSelf.mainExhausted = (NSInteger)chats.count < strongSelf.mainLimit;
		[[TGClient shared] chatsInList:TGChatListArchive limit:strongSelf.archiveLimit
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
			@"title" : TGChatTitle(chat, [[TGClient shared] savedMessagesChatId]) ?: @""}];
	}
}

- (void)finishLoad {
	self.loaded = YES;
	self.loadingMore = NO;
	[self refreshScreen];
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
	if (!self.mainExhausted) {
		self.mainLimit += 200;
		[[TGClient shared] loadMoreChatsInList:TGChatListMain limit:200];
	}
	if (!self.archiveExhausted) {
		self.archiveLimit += 100;
		[[TGClient shared] loadMoreChatsInList:TGChatListArchive limit:100];
	}
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			[weakSelf refreshChats];
		});
}

- (NSArray *)chatRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *chat in self.pickerChats) {
		NSNumber *identifier = chat[@"id"];
		NSString *title = chat[@"title"];
		if (![title isKindOfClass:[NSString class]] || !title.length)
			title = TGStr_ChatList_UnnamedChat();
		TGTableRow *row = [TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"chat_%@", identifier]
															title:title
														 subtitle:@""
														   chatId:[identifier longLongValue]
														   action:^{
															   [weakSelf toggleChatId:identifier];
														   }];
		row.checked = [self.selection containsObject:identifier];
		[rows addObject:row];
	}
	return rows;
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
