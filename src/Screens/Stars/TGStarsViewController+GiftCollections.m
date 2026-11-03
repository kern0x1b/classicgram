#import "TGStarsViewController.h"
#import "TGFriendlyError.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Payments.h"
#import "TDLib.h"
#import "TGStarGiftService.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"

@interface TGStarsGiftCollectionTab : NSObject
@property (nonatomic, assign) int32_t collectionId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGStarsListViewController *holder;
@property (nonatomic, assign) CGPoint scrollOffset;
@property (nonatomic, assign) BOOL hasScrollOffset;
@end

@implementation TGStarsGiftCollectionTab
@end

@interface TGStarsGiftCollectionTabsController : NSObject
@property (nonatomic, weak) TGStarsViewController *owner;
@property (nonatomic, weak) TGStarsListViewController *host;
@property (nonatomic, strong) NSArray *tabs;
@property (nonatomic, assign) NSInteger activeIndex;
@property (nonatomic, assign) int64_t userId;
@property (nonatomic, copy) NSString *emptyText;
@property (nonatomic, copy) NSString *ownCollectionComment;
@property (nonatomic, copy) NSString *allGiftsComment;
- (void)selectTabAtIndex:(NSInteger)index;
@end

@implementation TGStarsGiftCollectionTabsController

- (void)selectTabAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.tabs.count)
		return;
	TGStarsListViewController *host = self.host;
	TGStarsViewController *owner = self.owner;
	if (!host || !owner)
		return;

	if (self.activeIndex >= 0 && self.activeIndex < (NSInteger)self.tabs.count) {
		TGStarsGiftCollectionTab *previous = self.tabs[(NSUInteger)self.activeIndex];
		previous.scrollOffset = host.tableView.contentOffset;
		previous.hasScrollOffset = YES;
		previous.holder.mirrorTarget = nil;
	}

	self.activeIndex = index;
	TGStarsGiftCollectionTab *tab = self.tabs[(NSUInteger)index];
	host.title = tab.title;
	host.comment = (tab.collectionId == 0) ? self.allGiftsComment : self.ownCollectionComment;
	BOOL isFirstLoad = (tab.holder == nil);
	if (isFirstLoad) {
		TGStarsListViewController *holder = [[TGStarsListViewController alloc] initWithTitle:tab.title];
		holder.loading = YES;
		holder.emptyText = (tab.collectionId == 0)
			? self.emptyText
			: TGStr_PeerInfo_Gifts_EmptyCollection_Title();
		tab.holder = holder;
	}

	TGStarsListViewController *holder = tab.holder;
	holder.mirrorTarget = host;
	host.rows = holder.rows;
	host.loading = holder.loading;
	host.moreAvailable = holder.moreAvailable;
	host.loadMoreBlock = holder.loadMoreBlock;
	host.emptyText = holder.emptyText.length ? holder.emptyText : self.emptyText;
	[host.tableView reloadData];
	if (tab.hasScrollOffset)
		[host.tableView setContentOffset:tab.scrollOffset animated:NO];
	else
		[host.tableView setContentOffset:CGPointMake(0, -host.tableView.contentInset.top) animated:NO];

	if (isFirstLoad) {
		int64_t userId = self.userId;
		[owner loadCollectionGiftsPage:@"" collectionId:tab.collectionId userId:userId
								   list:holder
							 allGiftIds:[NSMutableArray array]];
	}
}

@end

@implementation TGStarsViewController (GiftCollections)

- (void)pushGiftsOfCollection:(int32_t)collectionId name:(NSString *)name all:(NSArray *)allCollections {
	int64_t userId = [[TGClient shared].me[@"id"] longLongValue];
	NSString *resolvedName = name.length ? name : TGStr_Stars_Collection();

	NSMutableArray *tabs = [NSMutableArray array];
	TGStarsGiftCollectionTab *allTab = [[TGStarsGiftCollectionTab alloc] init];
	allTab.collectionId = 0;
	allTab.title = TGStr_ChatList_Tabs_All();
	[tabs addObject:allTab];

	NSInteger initialIndex = 0;
	for (TDGiftCollection *collection in allCollections) {
		int32_t otherId = collection.identifier;
		NSString *otherName = collection.name.length ? collection.name : TGStr_Stars_Collection();
		TGStarsGiftCollectionTab *tab = [[TGStarsGiftCollectionTab alloc] init];
		tab.collectionId = otherId;
		tab.title = otherName;
		if (otherId == collectionId)
			initialIndex = (NSInteger)tabs.count;
		[tabs addObject:tab];
	}

	TGStarsListViewController *host = [[TGStarsListViewController alloc] initWithTitle:resolvedName];
	NSMutableArray *tabTitles = [NSMutableArray array];
	for (TGStarsGiftCollectionTab *tab in tabs)
		[tabTitles addObject:tab.title];
	host.tabTitles = tabTitles;
	host.selectedTabIndex = initialIndex;
	host.loading = YES;
	host.emptyText = TGStr_Stars_NoGiftsYet();

	TGStarsGiftCollectionTabsController *tabsController = [[TGStarsGiftCollectionTabsController alloc] init];
	tabsController.owner = self;
	tabsController.host = host;
	tabsController.tabs = tabs;
	tabsController.activeIndex = -1;
	tabsController.userId = userId;
	tabsController.emptyText = TGStr_Stars_NoGiftsYet();
	tabsController.ownCollectionComment = TGStr_Stars_GiftCollections_TapAGiftToOpenItOrTakeItOut();
	tabsController.allGiftsComment = TGStr_Stars_GiftCollections_TapAGiftToOpenIt();

	host.onTabSelected = ^(NSInteger index) {
		[tabsController selectTabAtIndex:index];
	};

	[self.navigationController pushViewController:host animated:YES];
	[tabsController selectTabAtIndex:initialIndex];
}

- (void)loadCollectionGiftsPage:(NSString *)offset
					   collectionId:(int32_t)collectionId
							 userId:(int64_t)userId
							   list:(TGStarsListViewController *)list
						 allGiftIds:(NSMutableArray *)allGiftIds {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[[TGClient shared] receivedGiftsForUser:userId
								   collectionId:collectionId
										 offset:offset
										  limit:kStarsGiftPageSize
									 completion:^(NSArray *gifts, NSString *nextOffset, NSInteger total) {
										 (void)total;
										 typeof(self) strongSelf = weakSelf;
										 TGStarsListViewController *strongList = weakList;
										 if (!strongSelf || !strongList)
											 return;
										 if ([gifts isKindOfClass:[NSArray class]]) {
											 for (NSDictionary *gift in gifts) {
												 if (![gift isKindOfClass:[NSDictionary class]])
													 continue;
												 NSString *giftId = gift[@"giftId"];
												 if (![giftId isKindOfClass:[NSString class]] || !giftId.length)
													 continue;
												 [allGiftIds addObject:giftId];
											 }
											 for (NSDictionary *gift in gifts) {
												 if (![gift isKindOfClass:[NSDictionary class]])
													 continue;
												 NSString *giftId = gift[@"giftId"];
												 if (![giftId isKindOfClass:[NSString class]] || !giftId.length)
													 continue;
												 NSString *title = gift[@"title"];
												 if (![title isKindOfClass:[NSString class]] || !title.length)
													 title = TGStr_Gift_View_Title();
												 NSString *detail = nil;
												 if ([gift[@"isUnique"] boolValue]) {
													 NSString *currency = gift[@"valueCurrency"];
													 long long value = [gift[@"valueAmount"] longLongValue];
													 if ([currency isKindOfClass:[NSString class]] && currency.length && value > 0)
														 detail = [NSString stringWithFormat:@"%.2f %@", value / 100.0, currency];
												 } else {
													 long long stars = [gift[@"starCount"] longLongValue];
													 if (stars > 0)
														 detail = [strongSelf starsText:stars signed:NO];
												 }
												 NSDictionary *row = TGStarsRow(title, detail, nil, ^{
													 typeof(self) innerSelf = weakSelf;
													 if (!innerSelf)
														 return;
													 if (collectionId == 0) {
														 [innerSelf pushGiftDetails:gift];
														 return;
													 }
													 [innerSelf showSheetForCollectionGift:gift
																			  collectionId:collectionId
																				allGiftIds:allGiftIds];
												 });
												 [strongList appendRow:row];
											 }
										 }
										 BOOL hasMore = [nextOffset isKindOfClass:[NSString class]] && nextOffset.length > 0;
										 if (hasMore) {
											 strongList.loadMoreBlock = ^{
												 typeof(self) innerSelf = weakSelf;
												 TGStarsListViewController *innerList = weakList;
												 if (innerSelf && innerList)
													 [innerSelf loadCollectionGiftsPage:nextOffset collectionId:collectionId
																				 userId:userId
																				   list:innerList
																			 allGiftIds:allGiftIds];
											 };
										 }
										 [strongList finishLoadingWithMore:hasMore];
									 }];
}

- (void)showSheetForCollectionGift:(NSDictionary *)gift
					  collectionId:(int32_t)collectionId
						allGiftIds:(NSArray *)allGiftIds {
	NSString *giftId = gift[@"giftId"];
	NSString *title = gift[@"title"];
	BOOL canMoveToTop = allGiftIds.count > 1 && ![allGiftIds.firstObject isEqual:giftId];
	TGActionSheetAction *detailsAction =
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Stars_GiftDetails() action:@"details"];
	NSMutableArray *actions = [NSMutableArray arrayWithObject:detailsAction];
	if (canMoveToTop) {
		TGActionSheetAction *moveToTopAction =
			[[TGActionSheetAction alloc] initWithTitle:TGStr_PeerInfo_Gifts_Context_Pin() action:@"moveToTop"];
		[actions addObject:moveToTopAction];
	}
	TGActionSheetAction *removeAction =
		[[TGActionSheetAction alloc] initWithTitle:TGStr_PeerInfo_Gifts_Context_RemoveFromCollection()
											action:@"remove"
											  type:TGActionSheetActionTypeDestructive];
	[actions addObject:removeAction];
	TGActionSheetAction *cancelAction =
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel()
											action:@"cancel"
											  type:TGActionSheetActionTypeCancel];
	[actions addObject:cancelAction];
	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:[title isKindOfClass:[NSString class]] ? title : nil
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  typeof(self) strongSelf = weakSelf;
			  if (!strongSelf)
				  return;
			  strongSelf.currentActionSheet = nil;
			  if ([action isEqualToString:@"details"]) {
				  [strongSelf pushGiftDetails:gift];
				  return;
			  }
			  if ([action isEqualToString:@"moveToTop"]) {
				  NSMutableArray *reordered = [NSMutableArray arrayWithObject:giftId];
				  for (NSString *otherId in allGiftIds) {
					  if (![otherId isEqual:giftId])
						  [reordered addObject:otherId];
				  }
				  [TGStarGiftService reorderGiftIds:reordered
								 inCollectionWithId:collectionId
										 completion:^(__unused TDGiftCollection *updated, TDError *error) {
											 typeof(self) innerSelf = weakSelf;
											 if (innerSelf)
												 [innerSelf finishSimpleAction:error == nil
																	   failure:TGFriendlyErrorText(error.message, TGStr_Stars_TheGiftsCouldNotBeReordered())];
										 }];
				  return;
			  }
			  if (![action isEqualToString:@"remove"])
				  return;
			  [TGStarGiftService removeGiftIds:@[ giftId ]
					  fromCollectionWithId:collectionId
								completion:^(__unused TDGiftCollection *updated, TDError *error) {
									typeof(self) innerSelf = weakSelf;
									if (innerSelf)
										[innerSelf finishSimpleAction:error == nil
															  failure:TGFriendlyErrorText(error.message, TGStr_Stars_TheGiftCouldNotBeRemoved())];
								}];
		  }
			   target:self];
	UIView *presentationHost = [self sheetHostView];
	[self.currentActionSheet tg_showFromRect:CGRectMake(CGRectGetMidX(presentationHost.bounds), CGRectGetMidY(presentationHost.bounds), 1, 1)
									   inView:presentationHost];
}

- (void)pushGiftPickerForCollection:(int32_t)collectionId {
	TGStarsListViewController *list =
		[[TGStarsListViewController alloc] initWithTitle:TGStr_PeerInfo_Gifts_AddGifts()];
	list.loading = YES;
	list.emptyText = TGStr_Stars_GiftCollections_NoGifts();
	list.comment = TGStr_Stars_GiftCollections_TapAGiftToAddIt();
	[self.navigationController pushViewController:list animated:YES];
	[self loadGiftPickerPage:@"" collectionId:collectionId list:list];
}

- (void)loadGiftPickerPage:(NSString *)offset
			  collectionId:(int32_t)collectionId
					  list:(TGStarsListViewController *)list {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	int64_t userId = [[TGClient shared].me[@"id"] longLongValue];
	[[TGClient shared] receivedGiftsForUser:userId
							   collectionId:0
									 offset:offset
									  limit:kStarsGiftPageSize
								 completion:^(NSArray *gifts, NSString *nextOffset, NSInteger total) {
									 (void)total;
									 typeof(self) strongSelf = weakSelf;
									 TGStarsListViewController *strongList = weakList;
									 if (!strongSelf || !strongList)
										 return;
									 if ([gifts isKindOfClass:[NSArray class]]) {
										 for (NSDictionary *gift in gifts) {
											 if (![gift isKindOfClass:[NSDictionary class]])
												 continue;
											 NSString *giftId = gift[@"giftId"];
											 if (![giftId isKindOfClass:[NSString class]] || !giftId.length)
												 continue;
											 NSString *title = gift[@"title"];
											 if (![title isKindOfClass:[NSString class]] || !title.length)
												 title = TGStr_Gift_View_Title();
											 NSDictionary *row = TGStarsRow(title, nil, nil, ^{
												 typeof(self) innerSelf = weakSelf;
												 if (!innerSelf)
													 return;
												 [TGStarGiftService addGiftIds:@[ giftId ]
													   toCollectionWithId:collectionId
															   completion:^(__unused TDGiftCollection *updated, TDError *addError) {
																   typeof(self) doneSelf = weakSelf;
																   if (doneSelf)
																	   [doneSelf finishSimpleAction:addError == nil
																							failure:TGFriendlyErrorText(addError.message, TGStr_Stars_TheGiftCouldNotBeAdded())];
															   }];
											 });
											 [strongList appendRow:row];
										 }
									 }
									 BOOL hasMore = [nextOffset isKindOfClass:[NSString class]] && nextOffset.length > 0;
									 if (hasMore) {
										 strongList.loadMoreBlock = ^{
											 typeof(self) innerSelf = weakSelf;
											 TGStarsListViewController *innerList = weakList;
											 if (innerSelf && innerList)
												 [innerSelf loadGiftPickerPage:nextOffset collectionId:collectionId list:innerList];
										 };
									 }
									 [strongList finishLoadingWithMore:hasMore];
								 }];
}

- (NSDictionary *)collectionOpenActionForId:(int32_t)collectionId name:(NSString *)name all:(NSArray *)allCollections {
	__weak typeof(self) weakSelf = self;
	return TGStarsAction(TGStr_Stars_GiftCollections_OpenCollection(), nil, NO, ^{
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf pushGiftsOfCollection:collectionId name:name all:allCollections];
	});
}

- (NSDictionary *)collectionAddGiftActionForId:(int32_t)collectionId {
	__weak typeof(self) weakSelf = self;
	return TGStarsAction(TGStr_PeerInfo_Gifts_AddGifts(), nil, NO, ^{
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf pushGiftPickerForCollection:collectionId];
	});
}

- (NSDictionary *)collectionRenameActionForId:(int32_t)collectionId
								   controller:(TGStarsDetailViewController *)controller {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	return TGStarsAction(TGStr_PeerInfo_Gifts_RenameCollection(), nil, NO, ^{
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf promptWithTitle:TGStr_PeerInfo_Gifts_RenameCollection()
							message:TGStr_Stories_EditAlbum_Text()
						placeholder:TGStr_Contacts_SortByName()
							numeric:NO
						  maxLength:kStarsGiftCollectionNameMaxLength
						actionTitle:TGStr_Conversation_LinkDialogSave()
							handler:^(NSString *text) {
								typeof(self) innerSelf = weakSelf;
								TGStarsDetailViewController *strongController = weakController;
								if (!innerSelf || !strongController)
									return;
								strongController.busy = YES;
								[strongController.tableView reloadData];
								[TGStarGiftService renameGiftCollectionWithId:collectionId
																		 name:text
																   completion:^(__unused TDGiftCollection *renamed, TDError *error) {
																	   typeof(self) doneSelf = weakSelf;
																	   if (doneSelf)
																		   [doneSelf finishAction:strongController
																						  success:error == nil
																						  failure:TGFriendlyErrorText(error.message, TGStr_Stars_TheCollectionCouldNotBeRenamed())];
																   }];
							}];
	});
}

- (NSDictionary *)collectionMoveToTopActionForId:(int32_t)collectionId
											 all:(NSArray *)allCollections {
	__weak typeof(self) weakSelf = self;
	return TGStarsAction(TGStr_Stars_GiftCollections_MoveToTop(), nil, NO, ^{
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSMutableArray<NSNumber *> *ids = [NSMutableArray arrayWithObject:@(collectionId)];
		for (TDGiftCollection *other in allCollections) {
			if (other.identifier != collectionId)
				[ids addObject:@(other.identifier)];
		}
		[TGStarGiftService reorderGiftCollectionsWithIds:ids completion:^(__unused TDOk *result, TDError *error) {
			typeof(self) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			[innerSelf finishSimpleAction:error == nil
								  failure:TGFriendlyErrorText(error.message, TGStr_Stars_GiftCollections_ReorderFailed())];
		}];
	});
}

- (NSDictionary *)collectionDeleteActionForId:(int32_t)collectionId {
	__weak typeof(self) weakSelf = self;
	return TGStarsAction(TGStr_PeerInfo_Gifts_DeleteCollection(), nil, YES, ^{
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf confirmWithTitle:TGStr_PeerInfo_Gifts_DeleteCollection()
							 message:TGStr_PeerInfo_Gifts_RemoveCollectionConfirmation()
							  action:TGStr_PeerInfo_Gifts_RemoveCollectionAction()
							   block:^{
								   typeof(self) innerSelf = weakSelf;
								   if (!innerSelf)
									   return;
								   [TGStarGiftService deleteGiftCollectionWithId:collectionId completion:^(__unused TDOk *result, TDError *error) {
									   typeof(self) doneSelf = weakSelf;
									   if (!doneSelf)
										   return;
									   [doneSelf finishSimpleAction:error == nil
															failure:TGFriendlyErrorText(error.message, TGStr_Stars_GiftCollections_DeleteFailed())];
								   }];
							   }];
	});
}

- (void)pushCollection:(TDGiftCollection *)collection all:(NSArray *)allCollections {
	int32_t collectionId = collection.identifier;
	NSString *name = collection.name.length ? collection.name : TGStr_Stars_Collection();
	NSInteger count = collection.giftCount;

	NSArray *pairs = @[ @[ TGStr_PeerInfo_PaneGifts(), [NSString stringWithFormat:@"%d", (int)count] ] ];
	TGStarsDetailViewController *controller =
		[[TGStarsDetailViewController alloc] initWithTitle:name pairs:pairs comment:nil];
	NSMutableArray *actions = [NSMutableArray array];

	[actions addObject:[self collectionOpenActionForId:collectionId name:name all:allCollections]];
	[actions addObject:[self collectionAddGiftActionForId:collectionId]];
	[actions addObject:[self collectionRenameActionForId:collectionId controller:controller]];

	TDGiftCollection *first = allCollections.firstObject;
	if (allCollections.count > 1 && first.identifier != collectionId) {
		NSDictionary *moveToTopAction = [self collectionMoveToTopActionForId:collectionId all:allCollections];
		[actions addObject:moveToTopAction];
	}

	[actions addObject:[self collectionDeleteActionForId:collectionId]];

	controller.actions = actions;
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)showCollectionLimitReachedAlert {
	TGAlertView *alert = [[TGAlertView alloc]
		initWithTitle:TGStr_PeerInfo_Gifts_CollectionLimitReached_Title()
			  message:TGStr_PeerInfo_Gifts_CollectionLimitReached_Text()
	  cancelButtonTitle:TGStr_Common_OK()
			okButtonTitle:nil
		  completionBlock:nil];
	[alert show];
}

- (NSDictionary *)newCollectionRowForList:(TGStarsListViewController *)list count:(NSInteger)count {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	return TGStarsRow(TGStr_PeerInfo_Gifts_Context_NewCollection(), nil, nil, ^{
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *innerList = weakList;
		if (!strongSelf || !innerList)
			return;
		[TGStarGiftService giftCollectionCountMaxWithCompletion:^(TDOptionValueInteger *limit, TDError *error) {
			typeof(self) limitSelf = weakSelf;
			TGStarsListViewController *limitList = weakList;
			if (!limitSelf || !limitList)
				return;
			if (error != nil) {
				[limitSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
				return;
			}
			if (count >= (NSInteger)limit.value) {
				[limitSelf showCollectionLimitReachedAlert];
				return;
			}
			[limitSelf promptWithTitle:TGStr_PeerInfo_Gifts_Context_NewCollection()
							   message:TGStr_PeerInfo_Gifts_CreateCollection_Text()
						   placeholder:TGStr_Contacts_SortByName()
							   numeric:NO
							 maxLength:kStarsGiftCollectionNameMaxLength
						   actionTitle:TGStr_Common_Create()
							   handler:^(NSString *text) {
								   typeof(self) innerSelf = weakSelf;
								   TGStarsListViewController *createList = weakList;
								   if (!innerSelf || !createList)
									   return;
								   createList.loading = YES;
								   [createList.tableView reloadData];
								   [TGStarGiftService createGiftCollectionWithName:text
																		completion:^(__unused TDGiftCollection *created, TDError *createError) {
																			typeof(self) doneSelf = weakSelf;
																			TGStarsListViewController *doneList = weakList;
																			if (!doneSelf || !doneList)
																				return;
																			if (createError != nil) {
																				[doneList finishLoadingWithMore:NO];
																				[doneSelf showMessage:TGFriendlyErrorText(createError.message, TGStr_Stars_TheCollectionCouldNotBeCreated())];
																				return;
																			}
																			[doneSelf fillCollectionsList:doneList];
																		}];
							   }];
		}];
	});
}

- (void)fillCollectionsList:(TGStarsListViewController *)list {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[TGStarGiftService giftCollectionsWithCompletion:^(TDGiftCollections *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *strongList = weakList;
		if (!strongSelf || !strongList)
			return;
		[strongList.rows removeAllObjects];
		if (error != nil)
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
		NSArray<TDGiftCollection *> *all = result.collections;
		for (TDGiftCollection *collection in all) {
			NSString *name = collection.name.length ? collection.name : TGStr_Stars_Collection();
			NSString *giftCount = [NSString stringWithFormat:@"%d", (int)collection.giftCount];
			NSDictionary *row = TGStarsRow(name, nil, giftCount, ^{
				typeof(self) innerSelf = weakSelf;
				if (innerSelf)
					[innerSelf pushCollection:collection all:all];
			});
			[strongList appendRow:row];
		}
		[strongList appendRow:[strongSelf newCollectionRowForList:strongList count:all.count]];
		[strongList finishLoadingWithMore:NO];
	}];
}

- (void)pushGiftCollections {
	TGStarsListViewController *list =
		[[TGStarsListViewController alloc] initWithTitle:TGStr_Stars_MyCollections()];
	list.loading = YES;
	list.emptyText = TGStr_Stars_GiftCollections_NoCollections();
	list.comment = TGStr_Stars_GiftCollections_CollectionsGroupTheGiftsShownOnYourProfile();
	[self.navigationController pushViewController:list animated:YES];
	[self fillCollectionsList:list];
}

- (void)pushCollectionPickerForGift:(NSString *)giftId {
	TGStarsListViewController *list =
		[[TGStarsListViewController alloc] initWithTitle:TGStr_PeerInfo_Gifts_Context_AddToCollection()];
	list.loading = YES;
	list.emptyText = TGStr_Stars_GiftCollections_NoCollections();
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[self.navigationController pushViewController:list animated:YES];
	[TGStarGiftService giftCollectionsWithCompletion:^(TDGiftCollections *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *strongList = weakList;
		if (!strongSelf || !strongList)
			return;
		if (error != nil)
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
		for (TDGiftCollection *collection in result.collections) {
			int32_t collectionId = collection.identifier;
			NSString *name = collection.name.length ? collection.name : TGStr_Stars_Collection();
			[strongList appendRow:TGStarsRow(name, nil, nil, ^{
				typeof(self) innerSelf = weakSelf;
				if (!innerSelf)
					return;
				[TGStarGiftService addGiftIds:@[ giftId ]
					   toCollectionWithId:collectionId
							   completion:^(__unused TDGiftCollection *updated, TDError *addError) {
								   typeof(self) doneSelf = weakSelf;
								   if (doneSelf)
									   [doneSelf finishSimpleAction:addError == nil
															failure:TGFriendlyErrorText(addError.message, TGStr_Stars_TheGiftCouldNotBeAdded())];
							   }];
			})];
		}
		[strongList finishLoadingWithMore:NO];
	}];
}

@end
