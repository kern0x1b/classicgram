#import "TGProfileViewControllerInternal.h"
#import "TGProfileListBridge.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGListBackground.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGStickerDerivation.h"
#import "TGUserStatusDerivation.h"
#import "TGContactsService.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGProfileDetailItem.h"
#import "TGProfileDetailItemBuilder.h"
#import "TGProfileDetailRowData.h"
#import "TGProfileDetailRowHeight.h"
#import "TGProfileButtonsRowData.h"
#import "TGProfileSectionMetrics.h"
#import "TGProfileStyle.h"
#import "TGTableScreen.h"
#import "TGUserDisplayNameStore.h"
#import "TGProfileService.h"
#import "TGStoryService.h"
#import "TGContactsService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGLottieView.h"
#import "TGIcons.h"
#import "TGCallViewController.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGChatViewController.h"
#import "TGProfileModels.h"
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGHexColour.h"
#import "TDAudio.h"
#import "TDFile.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGProfileViewControllerListCategories.h"

@implementation TGProfileViewController (Models)

- (NSString *)profileTitle {
	if (self.chatId && [TGContactsService isSecretChat:self.chatId])
		return [NSString stringWithFormat:@"   %@", TGStr_SecretChat_Title()];
	if (!self.userId && self.chatId)
		return TGStr_GroupInfo_Title();
	return TGStr_UserInfo_Title();
}

- (BOOL)isGroupProfile {
	return self.userId == 0 && self.chatId != 0;
}

- (void)loadModelsWithCompletion:(void (^)(TGProfileModels *container, NSError *error))completion {
	[self updateListModels];
	TGProfileModels *container = [[TGProfileModels alloc] init];
	container.details = self.list.detailsModels ?: @[];
	container.actions = self.list.actionsModels ?: @[];
	container.manage = self.list.manageModels ?: @[];
	container.members = self.list.membersModels ?: @[];
	container.photos = self.overlayPhotos ?: @[];
	completion(container, nil);
}

- (CGFloat)detailContentWidth {
	CGFloat width = self.tableView.bounds.size.width;
	CGFloat inset = self.groupedInset > 0.5f ? self.groupedInset : 10;
	return MAX(80, width - inset * 2);
}

- (NSArray *)detailModels {
	NSMutableArray *models = [NSMutableArray array];
	CGFloat width = [self detailContentWidth];
	for (NSArray *pair in self.details) {
		TGProfileDetailItem *item = [TGProfileDetailItemBuilder itemFromPair:pair isSongPlaying:[self isSongPlaying]];
		if (!item)
			continue;
		NSString *value = pair.count > 1 ? pair[1] : nil;
		TGProfileDetailRowData *data = [[TGProfileDetailRowData alloc] init];
		data.item = item;
		data.textToCopy = value.length ? value : nil;
		NSString *identifier = [NSString stringWithFormat:@"detail-%@", pair.firstObject];
		CGFloat height = ceil(TGProfileDetailRowHeightForValue(item.valueText, [UIFont boldSystemFontOfSize:15], width));
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = identifier;
		model[@"title"] = item.labelText ?: @"";
		model[@"detail"] = item.valueText ?: @"";
		model[@"height"] = @((NSInteger)height);
		model[@"selectable"] = @(item.selectable);
		model[@"detailData"] = data;
		[models addObject:model];
	}
	NSArray *gifts = self.gifts;
	for (NSInteger index = 0; index < (NSInteger)gifts.count; index++) {
		NSArray *pair = @[ @"gift", [self detailGiftValueAtIndex:index] ];
		TGProfileDetailItem *item = [TGProfileDetailItemBuilder itemFromPair:pair isSongPlaying:[self isSongPlaying]];
		if (!item)
			continue;
		TGProfileDetailRowData *data = [[TGProfileDetailRowData alloc] init];
		data.item = item;
		CGFloat height = ceil(TGProfileDetailRowHeightForValue(item.valueText, [UIFont boldSystemFontOfSize:15], width));
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = [NSString stringWithFormat:@"gift-%ld", (long)index];
		model[@"title"] = item.labelText ?: @"";
		model[@"detail"] = item.valueText ?: @"";
		model[@"height"] = @((NSInteger)height);
		model[@"selectable"] = @(NO);
		model[@"detailData"] = data;
		[models addObject:model];
	}
	return models;
}

- (TGProfileButtonsRowData *)buttonsDataWithLeft:(NSDictionary *)left right:(NSDictionary *)right {
	TGProfileButtonsRowData *data = [[TGProfileButtonsRowData alloc] init];
	data.leftAction = [left[@"action"] integerValue];
	data.leftTitle = left[@"title"];
	data.leftEnabled = !TGProfileBool(left[@"disabled"]);
	data.rightAction = [right[@"action"] integerValue];
	data.rightTitle = right[@"title"];
	data.rightEnabled = right != nil && !TGProfileBool(right[@"disabled"]);
	__weak typeof(self) weakSelf = self;
	data.tapped = ^(TGProfileAction action, UIView *anchor) {
		[weakSelf performAction:action anchor:anchor];
	};
	return data;
}

- (NSArray *)actionModels {
	NSArray *items = [self actionItems];
	NSInteger rowCount = ((NSInteger)items.count + 1) / 2;
	NSMutableArray *models = [NSMutableArray array];
	for (NSInteger row = 0; row < rowCount; row++) {
		NSDictionary *left = items[row * 2];
		BOOL hasRight = row * 2 + 1 < (NSInteger)items.count;
		NSDictionary *right = hasRight ? items[row * 2 + 1] : nil;
		BOOL lastRow = row + 1 >= rowCount;
		NSInteger height = (NSInteger)(lastRow ? kButtonsRowHeight : kButtonsRowHeight + kButtonsRowGutter);
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = [NSString stringWithFormat:@"actions-%ld", (long)row];
		model[@"height"] = @(height);
		model[@"buttonsData"] = [self buttonsDataWithLeft:left right:right];
		[models addObject:model];
	}
	return models;
}

- (NSArray *)manageModels {
	NSMutableArray *models = [NSMutableArray array];
	for (NSArray *item in self.manageRows) {
		TGProfileManageRow row = item.count > 1 ? [item[1] integerValue] : TGProfileManageRowVideoChat;
		NSString *title = item.count > 0 ? item[0] : nil;
		NSString *detail = item.count > 2 ? item[2] : nil;
		BOOL isSwitch = row == TGProfileManageRowViewAsTopics;
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = [NSString stringWithFormat:@"manage-%@", TGProfileManageRowIdentifier(row)];
		model[@"row"] = @(row);
		model[@"title"] = title ?: @"";
		model[@"detail"] = detail ?: @"";
		model[@"on"] = @(self.viewAsTopics);
		model[@"isSwitch"] = @(isSwitch);
		[models addObject:model];
	}
	return models;
}

- (NSArray *)memberModels {
	NSMutableArray *models = [NSMutableArray array];
	for (id member in self.members) {
		if (![member isKindOfClass:[NSDictionary class]])
			continue;
		int64_t userId = TGProfileInt64(member[@"id"]);
		NSString *name = TGProfileText(member[@"name"]) ?: TGProfileText([TGUserDisplayNameStore nameForUserId:userId]);
		TDChatMemberStatusKind status = [member[@"status"] integerValue];
		NSString *role = status == TDChatMemberStatusKindChatMemberStatusCreator ? @"owner"
			: (status == TDChatMemberStatusKindChatMemberStatusAdministrator ? @"admin" : @"");
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = [NSString stringWithFormat:@"member-%lld", userId];
		model[@"userId"] = @(userId);
		model[@"title"] = name ?: @"";
		model[@"detail"] = role;
		model[@"hasUser"] = @(userId != 0);
		[models addObject:model];
	}
	return models;
}

- (void)updateListModels {
	self.list.detailsModels = [self detailModels];
	self.list.actionsModels = [self actionModels];
	self.list.manageModels = [self manageModels];
	self.list.membersModels = [self memberModels];
}

- (void)refreshScreen {
	[self updateListModels];
	[super refreshScreen];
}

#pragma mark derived getters

- (BOOL)isPlain {
	return [self profileTableStyle] == TGTableStylePlain;
}

- (TGTableStyle)profileTableStyle {
	return TGTableStyleGrouped;
}

- (NSString *)pageTitle {
	return [self profileTitle];
}

- (BOOL)showsStory {
	return self.canPostStory;
}

- (BOOL)showsPersonal {
	return self.personalChatId != 0;
}

- (BOOL)showsManage {
	return self.manageRows.count > 0;
}

- (BOOL)showsMembers {
	return self.members.count > 0;
}

- (BOOL)showsDelete {
	return self.userId != 0 && self.contact;
}

- (id)storyData {
	NSDictionary *left = @{@"action": @(TGProfileActionStory), @"title": TGStr_Story_Privacy_PostStory()};
	return [self buttonsDataWithLeft:left right:nil];
}

- (NSString *)personalTitle {
	return self.personalChatTitle ?: TGStr_Channel_Setup_Title();
}

- (BOOL)notificationsVisible {
	return self.chatId != 0;
}

- (BOOL)notificationsOn {
	return !self.muted;
}

- (NSString *)sharedDetail {
	BOOL loaded = self.photosLoaded && self.filesLoaded;
	return loaded ? [NSString stringWithFormat:@"%lu", (unsigned long)(self.photoCount + self.fileCount)] : nil;
}

- (BOOL)sharedBusy {
	return !(self.photosLoaded && self.filesLoaded);
}

#pragma mark header bridge

- (NSString *)statusRowValueFor:(TDEmojiStatus *)status emoji:(NSString *)emoji {
	NSString *text = TGEmojiStatusGiftTitle(status);
	NSTimeInterval expires = status.expirationDate;
	if (expires > [[NSDate date] timeIntervalSince1970]) {
		NSString *until = TGStr_Channel_AdminLog_MessageRestrictedUntil([TGDateUtils stringForUntil:(int)expires]);
		text = text.length ? [NSString stringWithFormat:@"%@, %@", text, until] : until;
	}
	if (!text.length)
		return emoji;
	return [NSString stringWithFormat:@"%@  %@", text, (emoji ?: @"")];
}

- (void)setDetail:(NSString *)value forLabel:(NSString *)label {
	NSMutableArray *rows = [self.details mutableCopy] ?: [NSMutableArray array];
	BOOL replaced = NO;
	for (NSInteger i = 0; i < rows.count; i++) {
		NSArray *pair = rows[i];
		if (pair.count > 0 && [pair[0] isEqualToString:label]) {
			rows[i] = @[ label, value ];
			replaced = YES;
			break;
		}
	}
	if (!replaced)
		[rows addObject:@[ label, value ]];
	self.details = rows;
	[self refreshScreen];
}

@end
