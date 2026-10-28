#import "TGClient+ChatState.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGDateUtils.h"
#import "TGStarsViewController.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Payments.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPaymentWebViewController.h"
#import "TGPaymentsDerivation.h"
@implementation TGStarsViewController (Invoices)

- (NSArray *)pairsForPaymentForm:(NSDictionary *)form {
	BOOL isStars = [form[@"isStars"] boolValue];

	NSMutableArray *pairs = [NSMutableArray array];
	NSString *currency = form[@"currency"];
	if (isStars) {
		[pairs addObject:@[ TGStr_Chat_PostSuggestion_TablePrice(), [self starsText:[form[@"starCount"] longLongValue] signed:NO] ]];
	} else {
		if ([currency isKindOfClass:[NSString class]] && currency.length) {
			[pairs addObject:@[ TGStr_Chat_PostSuggestion_TablePrice(), [NSString stringWithFormat:@"%@ %@", currency, TGPayDecimalAmount([form[@"totalAmount"] longLongValue], currency)] ]];
		}
	}
	NSArray *parts = form[@"priceParts"];
	if ([parts isKindOfClass:[NSArray class]]) {
		for (NSDictionary *part in parts) {
			if (![part isKindOfClass:[NSDictionary class]])
				continue;
			NSString *label = part[@"label"];
			if (![label isKindOfClass:[NSString class]] || !label.length)
				continue;
			[pairs addObject:@[ label, TGPayDecimalAmount([part[@"amount"] longLongValue], currency) ]];
		}
	}
	int64_t sellerId = [form[@"sellerBotUserId"] longLongValue];
	if (sellerId) {
		NSString *seller = [[TGClient shared] nameForUserId:sellerId];
		if (seller.length)
			[pairs addObject:@[ TGStr_Stars_Invoice_Seller(), seller ]];
	}

	return pairs;
}

- (NSDictionary *)payWithStarsActionForForm:(NSDictionary *)form
									  price:(long long)price
								 controller:(TGStarsDetailViewController *)controller {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	return TGStarsAction(TGStr_Stars_Transfer_PayWithStars(),
		[self starsText:price signed:NO], NO, ^{
			typeof(self) strongSelf = weakSelf;
			TGStarsDetailViewController *strongController = weakController;
			if (!strongSelf || !strongController)
				return;
			NSString *itemTitle = [form[@"title"] isKindOfClass:[NSString class]] ? form[@"title"] : @"";
			NSString *sellerName = [[TGClient shared] nameForUserId:[form[@"sellerBotUserId"] longLongValue]];
			NSString *message = (itemTitle.length && sellerName.length)
				? TGStr_Stars_Transfer_Info(itemTitle, sellerName, [strongSelf starsText:price signed:NO])
				: TGStr_Stars_WillBeTakenFromYourBalance([strongSelf starsText:price signed:NO]);
			[strongSelf confirmWithTitle:TGStr_Stars_Transfer_PayWithStars()
								 message:message
								  action:TGStr_Checkout_PayNone()
								   block:^{
									   typeof(self) innerSelf = weakSelf;
									   if (!innerSelf || strongController.busy)
										   return;
									   strongController.busy = YES;
									   [strongController.tableView reloadData];
									   [[TGClient shared] payStarsPaymentForm:form completion:^(TDError *error) {
										   typeof(self) doneSelf = weakSelf;
										   if (doneSelf)
											   [doneSelf finishAction:strongController
															  success:error == nil
															  failure:TGStr_Stars_ThePaymentWasNotAccepted()];
									   }];
								   }];
		});
}

- (void)pushPaymentForm:(NSDictionary *)form {
	[self pushPaymentForm:form intoNavigation:self.navigationController];
}

- (void)pushPaymentForm:(NSDictionary *)form
		 intoNavigation:(UINavigationController *)nav {
	NSString *title = form[@"title"];
	if (![title isKindOfClass:[NSString class]] || !title.length)
		title = TGStr_Watch_Message_Invoice();
	BOOL isStars = [form[@"isStars"] boolValue];

	NSString *description = form[@"description"];
	if (![description isKindOfClass:[NSString class]] || !description.length)
		description = nil;

	NSArray *pairs = [self pairsForPaymentForm:form];
	TGStarsDetailViewController *controller =
		[[TGStarsDetailViewController alloc] initWithTitle:title pairs:pairs comment:description];
	if (self.explicitNavigationController)
		controller.retainedHost = self;
	if (isStars) {
		long long price = [form[@"starCount"] longLongValue];
		NSDictionary *payAction = [self payWithStarsActionForForm:form price:price controller:controller];
		[controller setActions:@[ payAction ]];
		controller.actionsComment = TGStr_Stars_Invoice_ExpiresPaySoonAfterOpening();
	} else {
		NSString *providerType = form[@"providerType"];
		NSString *providerUrl = form[@"providerUrl"];
		if ([providerType isEqualToString:@"paymentProviderOther"] && providerUrl.length) {
			NSDictionary *payAction = [self payWithHostedPageActionForForm:form url:providerUrl controller:controller];
			[controller setActions:@[ payAction ]];
			controller.actionsComment = TGStr_Stars_Invoice_YouWillPayOnTheProvidersPage();
		} else {
			controller.actionsComment = nil;
			controller.comment = description.length
				? [NSString stringWithFormat:@"%@\n\n%@", description, TGStr_Stars_Invoice_NeedsACardEnteredDirectly()]
				: TGStr_Stars_Invoice_NeedsACardEnteredDirectly();
		}
	}
	[nav pushViewController:controller animated:YES];
}

- (NSDictionary *)payWithHostedPageActionForForm:(NSDictionary *)form
											 url:(NSString *)url
									  controller:(TGStarsDetailViewController *)controller {
	__weak TGStarsDetailViewController *weakController = controller;
	NSString *priceLabel = @"";
	NSArray *pairs = [self pairsForPaymentForm:form];
	if (pairs.count && [pairs[0] isKindOfClass:[NSArray class]] &&
		[pairs[0] count] > 1)
		priceLabel = pairs[0][1];
	return TGStarsAction(TGStr_Checkout_PayNone(), priceLabel, NO, ^{
		TGStarsDetailViewController *strongController = weakController;
		if (!strongController || strongController.busy)
			return;
		strongController.busy = YES;
		[strongController.tableView reloadData];
		TGPaymentWebViewController *web =
			[[TGPaymentWebViewController alloc] initWithURLString:url];
		[strongController.navigationController pushViewController:web animated:YES];
	});
}

+ (void)presentInvoiceNamed:(NSString *)name
		 fromViewController:(UIViewController *)presenter {
	UINavigationController *nav = presenter.navigationController;
	if (!nav || !name.length)
		return;
	[[TGClient shared] paymentFormForInvoiceName:name
									  completion:^(NSDictionary *form, TDError *error) {
										  if (error != nil)
											  return;
										  TGStarsViewController *host = [[TGStarsViewController alloc] init];
										  host.explicitNavigationController = nav;
										  [host pushPaymentForm:form intoNavigation:nav];
									  }];
}

+ (void)presentInvoiceForMessage:(int64_t)messageId
							chat:(int64_t)chatId
			  fromViewController:(UIViewController *)presenter {
	UINavigationController *nav = presenter.navigationController;
	if (!nav)
		return;
	TGClient *client = [TGClient shared];
	[client paymentFormForMessage:messageId
						   inChat:chatId
					   completion:^(NSDictionary *form, TDError *error) {
						   if (error != nil) {
							   NSString *message = TGFriendlyErrorText(error.message, TGStr_Chat_ErrorInvoiceNotFound());
							   TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@""
																			   message:message
																	 cancelButtonTitle:nil
																		 okButtonTitle:TGStr_Common_OK()
																	   completionBlock:nil];
							   [alert show];
							   return;
						   }
						   TGStarsViewController *host = [[TGStarsViewController alloc] init];
						   host.explicitNavigationController = nav;
						   [host pushPaymentForm:form intoNavigation:nav];
					   }];
}

+ (void)presentReceiptForMessage:(int64_t)messageId
							chat:(int64_t)chatId
			  fromViewController:(UIViewController *)presenter {
	UINavigationController *nav = presenter.navigationController;
	if (!nav)
		return;
	TGClient *client = [TGClient shared];
	[client paymentReceiptForMessage:messageId
							  inChat:chatId
						  completion:^(NSDictionary *receipt) {
							  if (![receipt isKindOfClass:[NSDictionary class]]) {
								  NSString *message = TGStr_Stars_TheReceiptIsNotAvailable();
								  TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@""
																				  message:message
																		cancelButtonTitle:nil
																			okButtonTitle:TGStr_Common_OK()
																		  completionBlock:nil];
								  [alert show];
								  return;
							  }
							  TGStarsViewController *host = [[TGStarsViewController alloc] init];
							  host.explicitNavigationController = nav;
							  [host pushReceipt:receipt intoNavigation:nav];
						  }];
}

static NSMutableSet *TGPendingPaidMediaUnlocks;

static NSString *TGPaidMediaUnlockKey(int64_t chatId, int64_t messageId) {
	return [NSString stringWithFormat:@"%lld:%lld", chatId, messageId];
}

+ (void)resetPaidMediaUnlocksForAccountSwitch {
	[TGPendingPaidMediaUnlocks removeAllObjects];
}

+ (void)presentPaidMediaUnlockForMessage:(int64_t)messageId
									chat:(int64_t)chatId
							   starCount:(long long)starCount
					  fromViewController:(UIViewController *)presenter {
	TGStarsViewController *host = [[TGStarsViewController alloc] init];
	[host confirmWithTitle:TGStr_Stars_Transfer_UnlockTitle()
				   message:TGStr_Stars_Transfer_UnlockInfo([host starsText:starCount signed:NO])
					action:TGStr_Stars_Transfer_Pay()
					 block:^{
						 NSString *key = TGPaidMediaUnlockKey(chatId, messageId);
						 if (!TGPendingPaidMediaUnlocks)
							 TGPendingPaidMediaUnlocks = [NSMutableSet set];
						 if ([TGPendingPaidMediaUnlocks containsObject:key])
							 return;
						 [TGPendingPaidMediaUnlocks addObject:key];
						 TGClient *client = [TGClient shared];
						 [client unlockPaidMediaInMessage:messageId
												   inChat:chatId
											   completion:^(TDError *error) {
												   [TGPendingPaidMediaUnlocks removeObject:key];
												   if (error == nil)
													   return;
												   NSString *message = TGStr_Stars_MediaCouldNotBeUnlocked();
												   TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@""
																								   message:message
																						 cancelButtonTitle:nil
																							 okButtonTitle:TGStr_Common_OK()
																						   completionBlock:nil];
												   [alert show];
											   }];
					 }];
}

- (NSArray *)pairsForReceipt:(NSDictionary *)receipt {
	BOOL isStars = [receipt[@"isStars"] boolValue];
	NSMutableArray *pairs = [NSMutableArray array];
	NSString *currency = receipt[@"currency"];
	if (isStars) {
		[pairs addObject:@[ TGStr_Chat_PostSuggestion_TablePrice(), [self starsText:[receipt[@"starCount"] longLongValue] signed:NO] ]];
	} else {
		if ([currency isKindOfClass:[NSString class]] && currency.length)
			[pairs addObject:@[ TGStr_Chat_PostSuggestion_TablePrice(), [NSString stringWithFormat:@"%@ %@", currency, TGPayDecimalAmount([receipt[@"totalAmount"] longLongValue], currency)] ]];
	}
	NSArray *parts = receipt[@"priceParts"];
	if ([parts isKindOfClass:[NSArray class]]) {
		for (NSDictionary *part in parts) {
			if (![part isKindOfClass:[NSDictionary class]])
				continue;
			NSString *label = part[@"label"];
			if (![label isKindOfClass:[NSString class]] || !label.length)
				continue;
			[pairs addObject:@[ label, TGPayDecimalAmount([part[@"amount"] longLongValue], currency) ]];
		}
	}
	NSTimeInterval date = [receipt[@"date"] doubleValue];
	if (date > 0) {
		[pairs addObject:@[ TGStr_Stars_Transaction_Date(),
			[TGDateUtils stringForFullDateAndTime:(int)date] ]];
	}
	NSString *credentialsTitle = receipt[@"credentialsTitle"];
	if ([credentialsTitle isKindOfClass:[NSString class]] && credentialsTitle.length)
		[pairs addObject:@[ TGStr_Stars_Invoice_PaidWith(), credentialsTitle ]];
	NSString *shippingOption = receipt[@"shippingOption"];
	if ([shippingOption isKindOfClass:[NSString class]] && shippingOption.length)
		[pairs addObject:@[ TGStr_Checkout_ShippingMethod(), shippingOption ]];
	int64_t sellerId = [receipt[@"sellerBotUserId"] longLongValue];
	if (sellerId) {
		NSString *seller = [[TGClient shared] nameForUserId:sellerId];
		if (seller.length)
			[pairs addObject:@[ TGStr_Stars_Invoice_Seller(), seller ]];
	}
	NSString *transactionId = receipt[@"transactionId"];
	if ([transactionId isKindOfClass:[NSString class]] && transactionId.length)
		[pairs addObject:@[ TGStr_Stars_Transaction_Id(), transactionId ]];
	return pairs;
}

- (void)pushReceipt:(NSDictionary *)receipt intoNavigation:(UINavigationController *)nav {
	NSString *title = receipt[@"title"];
	if (![title isKindOfClass:[NSString class]] || !title.length)
		title = TGStr_Checkout_Receipt_Title();
	NSString *description = receipt[@"description"];
	if (![description isKindOfClass:[NSString class]] || !description.length)
		description = nil;
	NSArray *pairs = [self pairsForReceipt:receipt];
	TGStarsDetailViewController *controller =
		[[TGStarsDetailViewController alloc] initWithTitle:title pairs:pairs comment:description];
	if (self.explicitNavigationController)
		controller.retainedHost = self;
	[nav pushViewController:controller animated:YES];
}

@end
