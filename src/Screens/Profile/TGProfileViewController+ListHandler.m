#import "TGProfileViewController+ListHandler.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileListBridge.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGContactsService.h"
#import "TGProfileDetailItem.h"
#import "TGProfileDetailItemBuilder.h"
#import "TGProfileDetailRowData.h"
#import "TGProfileDetailRowHeight.h"
#import "TGProfileButtonsRowData.h"
#import "TGProfileSectionMetrics.h"
#import "TGProfileStyle.h"
#import "TGTableScreen.h"
#import "TGUserDisplayNameStore.h"
#import "TDAudio.h"
#import "TDFile.h"

@interface TGProfileViewController (ListHandlerInternal)

- (BOOL)isSongPlaying;
- (NSInteger)sectionHeaderHeightForKind:(NSString *)kind first:(BOOL)first empty:(BOOL)empty hasDetails:(BOOL)hasDetails;
- (double)sectionFooterHeightForKind:(NSString *)kind empty:(BOOL)empty;

@end

@implementation TGProfileViewController (ListHandler)

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion {
	[self updateListModels];
	completion(@{@"details": self.list.detailsModels ?: @[], @"actions": self.list.actionsModels ?: @[],
				 @"manage": self.list.manageModels ?: @[], @"members": self.list.membersModels ?: @[]}, nil);
}

- (BOOL)isSongPlaying {
	return self.songPlayer.playing && self.songPlayerFileId == self.profileAudioInfo.audio.identifier;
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
	data.leftKey = left[@"action"];
	data.leftTitle = left[@"title"];
	data.leftEnabled = !TGProfileBool(left[@"disabled"]);
	data.rightKey = right[@"action"];
	data.rightTitle = right[@"title"];
	data.rightEnabled = right != nil && !TGProfileBool(right[@"disabled"]);
	__weak typeof(self) weakSelf = self;
	data.tapped = ^(NSString *key, UIView *anchor) {
		[weakSelf performActionNamed:key anchor:anchor];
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
		NSString *action = item.count > 1 ? item[1] : nil;
		NSString *title = item.count > 0 ? item[0] : nil;
		NSString *detail = item.count > 2 ? item[2] : nil;
		BOOL isSwitch = [action isEqualToString:@"viewastopics"];
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = [NSString stringWithFormat:@"manage-%@", action ?: @""];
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
		NSString *status = TGProfileText(member[@"status"]);
		NSString *role = [status isEqualToString:@"creator"] ? @"owner"
			: ([status isEqualToString:@"administrator"] ? @"admin" : @"");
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

- (id)headerView {
	return self.headerContainerView;
}

- (NSInteger)headerHeight {
	return [self isGroupProfile] ? (NSInteger)kGroupTitleContainerHeight : (NSInteger)kTitleContainerHeight;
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
	NSDictionary *left = @{@"action": @"story", @"title": TGStr_Story_Privacy_PostStory()};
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

#pragma mark section metrics

- (BOOL)isFirstSection:(NSString *)kind {
	if (self.canPostStory)
		return [kind isEqualToString:@"story"];
	return [kind isEqualToString:@"details"];
}

- (NSInteger)sectionHeaderHeightForKind:(NSString *)kind first:(BOOL)first empty:(BOOL)empty hasDetails:(BOOL)hasDetails {
	BOOL group = [self isGroupProfile];
	BOOL secret = self.chatId != 0 && [TGContactsService isSecretChat:self.chatId];
	return (NSInteger)TGProfileSectionHeaderHeight(kind, first, group, secret, empty, hasDetails);
}

- (double)sectionFooterHeightForKind:(NSString *)kind empty:(BOOL)empty {
	if (empty)
		return 0;
	if ([self isGroupProfile])
		return 1;
	if ([kind isEqualToString:@"details"])
		return 0;
	return 1 + ([UIScreen mainScreen].scale > 1.5f ? 0.5f : 1.0f);
}

- (NSInteger)storyHeader {
	return [self sectionHeaderHeightForKind:@"story" first:[self isFirstSection:@"story"] empty:NO hasDetails:self.details.count > 0];
}
- (double)storyFooter { return [self sectionFooterHeightForKind:@"story" empty:NO]; }
- (NSInteger)detailsHeader {
	return [self sectionHeaderHeightForKind:@"details" first:[self isFirstSection:@"details"] empty:(self.details.count == 0 && self.gifts.count == 0) hasDetails:self.details.count > 0];
}
- (double)detailsFooter { return [self sectionFooterHeightForKind:@"details" empty:(self.details.count == 0 && self.gifts.count == 0)]; }
- (NSInteger)actionsHeader {
	return [self sectionHeaderHeightForKind:@"actions" first:[self isFirstSection:@"actions"] empty:[self actionItems].count == 0 hasDetails:self.details.count > 0];
}
- (double)actionsFooter { return [self sectionFooterHeightForKind:@"actions" empty:[self actionItems].count == 0]; }
- (NSInteger)personalHeader {
	return [self sectionHeaderHeightForKind:@"personal" first:[self isFirstSection:@"personal"] empty:NO hasDetails:self.details.count > 0];
}
- (double)personalFooter { return [self sectionFooterHeightForKind:@"personal" empty:NO]; }
- (NSInteger)manageHeader {
	return [self sectionHeaderHeightForKind:@"manage" first:[self isFirstSection:@"manage"] empty:self.manageRows.count == 0 hasDetails:self.details.count > 0];
}
- (double)manageFooter { return [self sectionFooterHeightForKind:@"manage" empty:self.manageRows.count == 0]; }
- (NSInteger)membersHeader {
	return [self sectionHeaderHeightForKind:@"members" first:[self isFirstSection:@"members"] empty:self.members.count == 0 hasDetails:self.details.count > 0];
}
- (double)membersFooter { return [self sectionFooterHeightForKind:@"members" empty:self.members.count == 0]; }
- (NSInteger)mediaHeader {
	return [self sectionHeaderHeightForKind:@"media" first:[self isFirstSection:@"media"] empty:NO hasDetails:self.details.count > 0];
}
- (double)mediaFooter { return [self sectionFooterHeightForKind:@"media" empty:NO]; }
- (NSInteger)deleteHeader {
	return [self sectionHeaderHeightForKind:@"delete" first:[self isFirstSection:@"delete"] empty:NO hasDetails:self.details.count > 0];
}
- (double)deleteFooter { return [self sectionFooterHeightForKind:@"delete" empty:NO]; }

#pragma mark actions

- (void)selectDetailsModel:(NSDictionary *)model {
	NSString *label = model[@"key"];
	if ([label hasPrefix:@"detail-"])
		label = [label substringFromIndex:[@"detail-" length]];
	if ([label isEqualToString:@"note"]) {
		[self editNote];
		return;
	}
	if ([label isEqualToString:@"about"]) {
		[self openBioEntityIfAny];
		return;
	}
	if ([label isEqualToString:@"groups in common"]) {
		[self openCommonGroups];
		return;
	}
	if ([label isEqualToString:@"invite link"]) {
		[self showInviteLinkActions];
		return;
	}
	if ([label isEqualToString:@"username"]) {
		if (self.usernameIsCollectible) {
			[self showCollectibleInfoForUsername:self.collectibleUsername];
			return;
		}
		[self showUsernameCode:model[@"detail"]];
		return;
	}
	if ([label isEqualToString:@"mobile"]) {
		[self dialPhoneNumber];
		return;
	}
	if ([label isEqualToString:@"song"]) {
		[self toggleSongPlayback];
		return;
	}
}

- (void)selectManageModel:(NSDictionary *)model {
	NSString *action = model[@"key"];
	if ([action hasPrefix:@"manage-"])
		action = [action substringFromIndex:[@"manage-" length]];
	[self openManageAction:action];
}

- (void)setManageModel:(NSDictionary *)model on:(BOOL)on {
	NSString *action = model[@"key"];
	if ([action hasPrefix:@"manage-"])
		action = [action substringFromIndex:[@"manage-" length]];
	if ([action isEqualToString:@"viewastopics"])
		[self applyViewAsTopics:on];
}

- (void)selectMembersModel:(NSDictionary *)model {
	NSNumber *userId = model[@"userId"];
	if (![userId isKindOfClass:[NSNumber class]] || [userId longLongValue] == 0)
		return;
	for (id member in self.members) {
		if (![member isKindOfClass:[NSDictionary class]])
			continue;
		if (TGProfileInt64(member[@"id"]) == [userId longLongValue]) {
			[self openMember:member];
			return;
		}
	}
}

- (void)openPersonal {
	[self openChatId:self.personalChatId title:self.personalChatTitle];
}

- (void)sharedMediaTapped {
	[self openSharedMedia];
}

- (void)notificationsChanged:(BOOL)value {
	[self setNotificationsOn:value];
}

- (void)deleteContact {
	[self deleteContactTapped];
}

@end
