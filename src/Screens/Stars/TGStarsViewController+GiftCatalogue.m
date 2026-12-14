#import "TGStarsViewController.h"
#import "TGFriendlyError.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStarGiftService.h"
#import "TGStarsDerivation.h"
#import "TDLib.h"
#import "TGClient+ChatList.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGChatService.h"
static NSString *TGStarsCanSendGiftBlockMessage(TDCanSendGiftResult *result, TDError *error) {
	if (error != nil)
		return TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
	if (result.kind == TDCanSendGiftResultKindCanSendGiftResultOk)
		return nil;
	NSString *reason = [result isKindOfClass:TDCanSendGiftResultFail.class] ? ((TDCanSendGiftResultFail *)result).reason.text : nil;
	return reason.length ? reason : TGStr_Gift_Options_GiftLocked_Title();
}

@implementation TGStarsViewController (GiftCatalogue)

- (void)pushUpgradePreviewForGiftId:(long long)giftId title:(NSString *)title {
	TGStarsDetailViewController *detailAlloc = [TGStarsDetailViewController alloc];
	TGStarsDetailViewController *controller =
		[detailAlloc initWithTitle:TGStr_Gift_Upgrade_Title()
							 pairs:@[ @[ TGStr_Channel_NotificationLoading(), @"..." ] ]
						   comment:nil];
	__weak TGStarsDetailViewController *weakController = controller;
	__weak typeof(self) weakSelf = self;
	[self.navigationController pushViewController:controller animated:YES];
	[TGStarGiftService giftUpgradePreviewWithRegularGiftId:giftId
												completion:^(TDGiftUpgradePreview *preview, TDError *error) {
													typeof(self) strongSelf = weakSelf;
													TGStarsDetailViewController *strongController = weakController;
													if (!strongSelf || !strongController)
														return;
													if (error != nil || preview == nil) {
														strongController.pairs = @[ @[ TGStr_Stars_GiftCatalogue_Preview(), TGFriendlyErrorText(error.message, TGStr_Gift_View_UnavailableTitle()) ] ];
														[strongController.tableView reloadData];
														return;
													}
													NSMutableArray *pairs = [NSMutableArray array];
													[pairs addObject:@[ TGStr_Gift_View_Title(), title.length ? title : TGStr_Gift_View_Title() ]];
													long long stars = TGStarsUpgradeStarCountForPreview(preview);
													if (stars > 0)
														[pairs addObject:@[ TGStr_Stars_GiftCatalogue_UpgradePrice(), [strongSelf starsText:stars signed:NO] ]];
													NSArray *labels = @[ TGStr_Gift_Variants_Models(), TGStr_Gift_Variants_Symbols(), TGStr_Gift_Variants_Backdrops() ];
													NSArray *variants = @[ preview.models, preview.symbols, preview.backdrops ];
													for (NSInteger index = 0; index < variants.count; index++)
														[pairs addObject:@[ labels[index],
															[NSString stringWithFormat:@"%d", (int)[variants[index] count]] ]];
													strongController.pairs = pairs;
													strongController.comment = TGStr_Stars_GiftCatalogue_UpgradedGiftPicksAtRandom();
													[strongController.tableView reloadData];
												}];
}

- (void)pushResaleListingsForGiftId:(long long)giftId title:(NSString *)title {
	TGStarsListViewController *list =
		[[TGStarsListViewController alloc] initWithTitle:TGStr_Gift_Options_Gift_Filter_Resale()];
	list.loading = YES;
	list.emptyText = TGStr_Stars_GiftCatalogue_NothingOnSale();
	list.comment = TGStr_Stars_GiftCatalogue_BuyingSpendsStarsImmediately();
	[self.navigationController pushViewController:list animated:YES];
	[self loadResaleListingsInto:list giftId:giftId offset:@""];
}

- (void)confirmBuyResoldGiftNamed:(NSString *)name price:(long long)price {
	__weak typeof(self) weakSelf = self;
	[self confirmWithTitle:TGStr_Gift_Buy_Confirm_Title()
				   message:TGStr_Gift_Buy_Resale_Confirm_Text([self starsText:price signed:NO])
					action:TGStr_Stars_GiftCatalogue_BuyButton()
					 block:^{
						 typeof(self) strongSelf = weakSelf;
						 if (!strongSelf)
							 return;
						 [TGStarGiftService buyResoldGiftWithName:name
														starCount:price
													   completion:^(TDGiftResaleResult *result, TDError *error) {
														   typeof(self) innerSelf = weakSelf;
														   if (!innerSelf)
															   return;
														   if (error == nil && [result isKindOfClass:TDGiftResaleResultPriceIncreased.class]) {
															   TDGiftResalePrice *newPrice = ((TDGiftResaleResultPriceIncreased *)result).price;
															   if ([newPrice isKindOfClass:TDGiftResalePriceStar.class]) {
																   long long newStarCount = ((TDGiftResalePriceStar *)newPrice).starCount;
																   if (newStarCount > 0) {
																	   [innerSelf confirmBuyResoldGiftNamed:name price:newStarCount];
																	   return;
																   }
															   }
														   }
														   BOOL bought = error == nil && [result isKindOfClass:TDGiftResaleResultOk.class];
														   [innerSelf finishSimpleAction:bought
																				 failure:TGFriendlyErrorText(error.message, TGStr_Stars_ThisGiftCouldNotBeBought())];
													   }];
					 }];
}

- (void)loadResaleListingsInto:(TGStarsListViewController *)list
						giftId:(long long)giftId
						offset:(NSString *)offset {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[TGStarGiftService giftsForResaleWithGiftId:giftId
										 offset:offset
										  limit:(int32_t)kStarsGiftPageSize
									 completion:^(TDGiftsForResale *result, TDError *error) {
										 typeof(self) strongSelf = weakSelf;
										 TGStarsListViewController *strongList = weakList;
										 if (!strongSelf || !strongList)
											 return;
										 if (error != nil) {
											 [strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
											 [strongList finishLoadingWithMore:NO];
											 return;
										 }
										 for (TDGiftForResale *forResale in result.gifts) {
											 TDUpgradedGift *gift = forResale.gift;
											 NSString *name = gift.name;
											 if (!name.length)
												 continue;
											 NSString *rowTitle = [NSString stringWithFormat:@"#%d", gift.number];
											 long long price = gift.resaleParameters.starCount;
											 NSString *priceText = [strongSelf starsText:price signed:NO];
											 NSDictionary *row = TGStarsRow(rowTitle, nil, priceText, ^{
												 typeof(self) innerSelf = weakSelf;
												 if (!innerSelf)
													 return;
												 [innerSelf confirmBuyResoldGiftNamed:name price:price];
											 });
											 [strongList appendRow:row];
										 }
										 NSString *next = result.nextOffset;
										 BOOL more = next.length > 0 && strongList.rows.count < (NSUInteger)result.totalCount;
										 if (more) {
											 strongList.loadMoreBlock = ^{
												 typeof(self) innerSelf = weakSelf;
												 TGStarsListViewController *innerList = weakList;
												 if (innerSelf && innerList)
													 [innerSelf loadResaleListingsInto:innerList giftId:giftId offset:next];
											 };
										 } else {
											 strongList.loadMoreBlock = nil;
										 }
										 [strongList finishLoadingWithMore:more];
									 }];
}

- (void)sendCatalogueGift:(TDAvailableGift *)gift
				   toUser:(int64_t)userId
					 name:(NSString *)name
				   anchor:(CGRect)anchor {
	long long giftId = gift.gift.identifier;
	__weak typeof(self) weakSelf = self;
	[TGStarGiftService canSendGiftWithId:giftId completion:^(TDCanSendGiftResult *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *blocked = TGStarsCanSendGiftBlockMessage(result, error);
		if (blocked) {
			[strongSelf showMessage:blocked];
			return;
		}
		[strongSelf continueSendCatalogueGift:gift toUser:userId name:name anchor:anchor];
	}];
}

- (void)continueSendCatalogueGift:(TDAvailableGift *)gift
						   toUser:(int64_t)userId
							 name:(NSString *)name
						   anchor:(CGRect)anchor {
	long long giftId = gift.gift.identifier;
	long long price = gift.gift.starCount;
	NSString *title = gift.title;
	__weak typeof(self) weakSelf = self;
	[self proceedIfEnoughStarsForPrice:price then:^{
		typeof(self) proceedSelf = weakSelf;
		if (!proceedSelf)
			return;
		[proceedSelf promptGiftMessageAndPrivacyWithAnchor:anchor completion:^(NSString *text, BOOL isPrivate) {
			typeof(self) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf confirmWithTitle:TGStr_PeerInfo_Gifts_SendGift()
								 message:TGStr_Gift_Buy_Confirm_GiftText(title.length
												 ? title
												 : TGStr_Stars_GiftCatalogue_ThisGift(), [strongSelf starsText:price signed:NO], name.length ? name : TGStr_Stars_GiftCatalogue_ThisContactLowercase())
								  action:TGStr_MediaPicker_Send()
								   block:^{
									   typeof(self) innerSelf = weakSelf;
									   if (!innerSelf)
										   return;
									   [TGStarGiftService sendGiftWithId:giftId
														   toUserWithId:userId
																   text:text
															  isPrivate:isPrivate
														  payForUpgrade:NO
															 completion:^(__unused TDOk *result, TDError *error) {
																 typeof(self) doneSelf = weakSelf;
																 if (doneSelf)
																	 [doneSelf finishSimpleAction:error == nil
																						  failure:TGFriendlyErrorText(error.message, TGStr_Stars_TheGiftCouldNotBeSent())];
															 }];
								   }];
		}];
	}];
}

- (void)sendCatalogueGift:(TDAvailableGift *)gift toChat:(int64_t)chatId anchor:(CGRect)anchor {
	long long giftId = gift.gift.identifier;
	__weak typeof(self) preflightWeakSelf = self;
	[TGStarGiftService canSendGiftWithId:giftId completion:^(TDCanSendGiftResult *result, TDError *error) {
		typeof(self) strongSelf = preflightWeakSelf;
		if (!strongSelf)
			return;
		NSString *blocked = TGStarsCanSendGiftBlockMessage(result, error);
		if (blocked) {
			[strongSelf showMessage:blocked];
			return;
		}
		[strongSelf continueSendCatalogueGift:gift toChat:chatId anchor:anchor];
	}];
}

- (void)continueSendCatalogueGift:(TDAvailableGift *)gift toChat:(int64_t)chatId anchor:(CGRect)anchor {
	long long giftId = gift.gift.identifier;
	long long price = gift.gift.starCount;
	NSString *title = gift.title;
	NSString *chatTitle = [TGChatService cachedTitleForChatId:chatId];
	__weak typeof(self) weakSelf = self;
	[self proceedIfEnoughStarsForPrice:price then:^{
		typeof(self) proceedSelf = weakSelf;
		if (!proceedSelf)
			return;
		[proceedSelf promptGiftMessageAndPrivacyWithAnchor:anchor completion:^(NSString *text, BOOL isPrivate) {
			typeof(self) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf confirmWithTitle:TGStr_PeerInfo_Gifts_SendGift()
								 message:TGStr_Gift_Buy_Confirm_GiftText(title.length
												 ? title
												 : TGStr_Stars_GiftCatalogue_ThisGift(), [strongSelf starsText:price signed:NO], chatTitle.length ? chatTitle : TGStr_HashtagSearch_ThisChat())
								  action:TGStr_MediaPicker_Send()
								   block:^{
									   typeof(self) innerSelf = weakSelf;
									   if (!innerSelf)
										   return;
									   [TGStarGiftService sendGiftWithId:giftId
														   toChatWithId:chatId
																   text:text
															  isPrivate:isPrivate
														  payForUpgrade:NO
															 completion:^(__unused TDOk *result, TDError *error) {
																 typeof(self) doneSelf = weakSelf;
																 if (doneSelf)
																	 [doneSelf finishSimpleAction:error == nil
																						  failure:TGFriendlyErrorText(error.message, TGStr_Stars_TheGiftCouldNotBeSent())];
															 }];
								   }];
		}];
	}];
}

- (NSArray *)pairsForCatalogueGift:(TDAvailableGift *)available {
	TDGift *gift = available.gift;
	NSMutableArray *pairs = [NSMutableArray array];
	[pairs addObject:@[ TGStr_Chat_PostSuggestion_TablePrice(), [self starsText:gift.starCount signed:NO] ]];
	long long upgrade = gift.upgradeStarCount;
	if (upgrade > 0)
		[pairs addObject:@[ TGStr_Gift_View_Upgrade(), [self starsText:upgrade signed:NO] ]];
	if (gift.isPremium)
		[pairs addObject:@[ TGStr_Premium_Premium(), TGStr_Common_Yes() ]];
	NSInteger resaleCount = available.resaleCount;
	if (resaleCount > 0) {
		[pairs addObject:@[ TGStr_Stars_GiftCatalogue_OnResale(), [NSString stringWithFormat:@"%d", (int)resaleCount] ]];
		long long minResale = available.minResaleStarCount;
		if (minResale > 0)
			[pairs addObject:@[ TGStr_Gift_View_From(), [self starsText:minResale signed:NO] ]];
	}

	return pairs;
}

- (NSDictionary *)catalogueSendToContactActionForGift:(TDAvailableGift *)gift detail:(TGStarsDetailViewController *)detail {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakDetail = detail;
	return TGStarsAction(TGStr_Stars_GiftCatalogue_SendToAContact(), nil, NO, ^{
		typeof(self) strongSelf = weakSelf;
		TGStarsDetailViewController *strongDetail = weakDetail;
		if (!strongSelf || !strongDetail)
			return;
		CGRect anchor = [strongDetail.tableView convertRect:strongDetail.selectedRowRect toView:nil];
		[strongSelf pickUserWithTitle:TGStr_PeerInfo_Gifts_SendGift()
							  handler:^(int64_t userId, NSString *name) {
								  typeof(self) innerSelf = weakSelf;
								  if (innerSelf)
									  [innerSelf sendCatalogueGift:gift toUser:userId name:name anchor:anchor];
							  }];
	});
}

- (NSDictionary *)catalogueSendToChannelActionForGift:(TDAvailableGift *)gift detail:(TGStarsDetailViewController *)detail {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakDetail = detail;
	return TGStarsAction(TGStr_Stars_GiftCatalogue_SendToAChannel(), nil, NO, ^{
		typeof(self) strongSelf = weakSelf;
		TGStarsDetailViewController *strongDetail = weakDetail;
		if (!strongSelf || !strongDetail)
			return;
		CGRect anchor = [strongDetail.tableView convertRect:strongDetail.selectedRowRect toView:nil];
		[strongSelf pickChatWithHandler:^(int64_t chatId) {
			typeof(self) innerSelf = weakSelf;
			if (innerSelf)
				[innerSelf sendCatalogueGift:gift toChat:chatId anchor:anchor];
		}];
	});
}

- (NSDictionary *)catalogueUpgradePreviewActionForGiftId:(long long)giftId
													   title:(NSString *)title {
	__weak typeof(self) weakSelf = self;
	return TGStarsAction(TGStr_Gift_Upgrade_Title(), nil, NO, ^{
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf pushUpgradePreviewForGiftId:giftId title:title];
	});
}

- (NSDictionary *)catalogueResaleActionForGiftId:(long long)giftId
										   title:(NSString *)title
										   count:(NSInteger)resaleCount {
	__weak typeof(self) weakSelf = self;
	return TGStarsAction(TGStr_Stars_GiftCatalogue_BuyFromResale(),
		[NSString stringWithFormat:@"%d", (int)resaleCount], NO, ^{
			typeof(self) strongSelf = weakSelf;
			if (strongSelf)
				[strongSelf pushResaleListingsForGiftId:giftId title:title];
		});
}

- (void)pushCatalogueGift:(TDAvailableGift *)available {
	NSString *title = available.title.length ? available.title : TGStr_Gift_View_Title();
	long long giftId = available.gift.identifier;
	long long upgrade = available.gift.upgradeStarCount;
	NSInteger resaleCount = available.resaleCount;

	TGStarsDetailViewController *detailAlloc = [TGStarsDetailViewController alloc];
	TGStarsDetailViewController *controller =
		[detailAlloc initWithTitle:title
							 pairs:[self pairsForCatalogueGift:available]
						   comment:nil];
	NSMutableArray *actions = [NSMutableArray array];

	if (self.giftPresetUserId) {
		int64_t presetUserId = self.giftPresetUserId;
		NSString *presetName = self.giftPresetName;
		__weak typeof(self) presetWeakSelf = self;
		__weak TGStarsDetailViewController *presetWeakController = controller;
		[actions addObject:TGStarsAction(
							   TGStr_Gift_Send_TitleTo(presetName.length ? presetName : TGStr_Stars_GiftCatalogue_ThisContact()),
							   nil, NO, ^{
								   typeof(self) strongSelf = presetWeakSelf;
								   if (strongSelf)
									   [strongSelf sendCatalogueGift:available toUser:presetUserId name:presetName anchor:[presetWeakController.tableView convertRect:presetWeakController.selectedRowRect toView:nil]];
							   })];
	} else if (self.giftPresetChatId) {
		int64_t presetChatId = self.giftPresetChatId;
		__weak typeof(self) presetWeakSelf = self;
		__weak TGStarsDetailViewController *presetWeakController = controller;
		[actions addObject:TGStarsAction(
							   TGStr_Gift_Send_TitleTo(self.giftPresetName.length ? self.giftPresetName : TGStr_Stars_GiftCatalogue_ThisChannel()),
							   nil, NO, ^{
								   typeof(self) strongSelf = presetWeakSelf;
								   if (strongSelf)
									   [strongSelf sendCatalogueGift:available toChat:presetChatId anchor:[presetWeakController.tableView convertRect:presetWeakController.selectedRowRect toView:nil]];
							   })];
	} else {
		[actions addObject:[self catalogueSendToContactActionForGift:available detail:controller]];
		[actions addObject:[self catalogueSendToChannelActionForGift:available detail:controller]];
	}

	if (upgrade > 0)
		[actions addObject:[self catalogueUpgradePreviewActionForGiftId:giftId title:title]];

	if (resaleCount > 0) {
		NSDictionary *resaleAction = [self catalogueResaleActionForGiftId:giftId
																	title:title
																	count:resaleCount];
		[actions addObject:resaleAction];
	}

	controller.actions = actions;
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)pushGiftCatalogue {
	TGStarsListViewController *list =
		[[TGStarsListViewController alloc] initWithTitle:TGStr_Gift_Options_Gift_Title()];
	list.loading = YES;
	list.emptyText = TGStr_Stars_GiftCatalogue_NoGiftsAvailable();
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[self.navigationController pushViewController:list animated:YES];
	[TGStarGiftService availableGiftsWithCompletion:^(TDAvailableGifts *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *strongList = weakList;
		if (!strongSelf || !strongList)
			return;
		if (error != nil)
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
		for (TDAvailableGift *available in result.gifts) {
			if (!available.gift)
				continue;
			NSString *title = available.title.length ? available.title : TGStr_Gift_View_Title();
			NSString *subtitle = [strongSelf starsText:available.gift.starCount signed:NO];
			NSInteger resaleCount = available.resaleCount;
			if (resaleCount > 0)
				subtitle = [NSString stringWithFormat:@"%@ · %@",
					subtitle, TGStr_Gift_Store_ForResale(resaleCount)];
			[strongList appendRow:TGStarsRow(title, subtitle, nil, ^{
				typeof(self) innerSelf = weakSelf;
				if (innerSelf)
					[innerSelf pushCatalogueGift:available];
			})];
		}
		[strongList finishLoadingWithMore:NO];
	}];
}

@end
