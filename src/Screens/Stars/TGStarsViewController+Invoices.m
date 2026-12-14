#import "TGClient+ChatState.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGDateUtils.h"
#import "TGStarsViewController.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGStarsService.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPaymentWebViewController.h"
#import "TGPaymentsDerivation.h"
#import "TGContactsService.h"

static NSArray *TGStarsSellerPair(int64_t sellerId) {
	NSString *seller = sellerId ? [TGContactsService nameForUserId:sellerId] : nil;
	return seller.length ? @[ TGStr_Stars_Invoice_Seller(), seller ] : nil;
}

static NSMutableArray *TGStarsInvoicePricePairs(TGStarsViewController *controller, BOOL isStars, int64_t starCount, NSString *currency, long long total, NSArray<TDLabeledPricePart *> *parts) {
	NSMutableArray *pairs = [NSMutableArray array];
	if (isStars)
		[pairs addObject:@[ TGStr_Chat_PostSuggestion_TablePrice(), [controller starsText:starCount signed:NO] ]];
	else if (currency.length)
		[pairs addObject:@[ TGStr_Chat_PostSuggestion_TablePrice(), [NSString stringWithFormat:@"%@ %@", currency, TGPayDecimalAmount(total, currency)] ]];
	for (TDLabeledPricePart *part in parts) {
		if (part.label.length)
			[pairs addObject:@[ part.label, TGPayDecimalAmount(part.amount, currency) ]];
	}
	return pairs;
}

@implementation TGStarsViewController (Invoices)

- (NSArray *)pairsForPaymentForm:(TDPaymentForm *)form {
	TDPaymentFormTypeStars *stars = [form.type isKindOfClass:TDPaymentFormTypeStars.class] ? (TDPaymentFormTypeStars *)form.type : nil;
	TDInvoice *invoice = [form.type isKindOfClass:TDPaymentFormTypeRegular.class] ? ((TDPaymentFormTypeRegular *)form.type).invoice : nil;
	NSMutableArray *pairs = TGStarsInvoicePricePairs(self, stars != nil, stars.starCount, invoice.currency, TGPayPartsTotal(invoice.priceParts), invoice.priceParts);
	NSArray *seller = TGStarsSellerPair(form.sellerBotUserId);
	if (seller)
		[pairs addObject:seller];
	return pairs;
}

- (NSDictionary *)payWithStarsActionForForm:(TDPaymentForm *)form
									invoice:(TDInputInvoice *)invoice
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
			NSString *itemTitle = form.productInfo.title;
			NSString *sellerName = [TGContactsService nameForUserId:form.sellerBotUserId];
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
									   [TGStarsService payStarsPaymentFormWithInputInvoice:invoice formId:form.identifier completion:^(TDError *error) {
										   typeof(self) doneSelf = weakSelf;
										   if (doneSelf)
											   [doneSelf finishAction:strongController
															  success:error == nil
															  failure:TGStr_Stars_ThePaymentWasNotAccepted()];
									   }];
								   }];
		});
}

- (void)pushPaymentForm:(TDPaymentForm *)form
				invoice:(TDInputInvoice *)invoice
		 intoNavigation:(UINavigationController *)nav {
	NSString *title = form.productInfo.title;
	if (!title.length)
		title = TGStr_Watch_Message_Invoice();
	NSString *description = form.productInfo.descriptionValue.text;
	if (!description.length)
		description = nil;

	NSArray *pairs = [self pairsForPaymentForm:form];
	TGStarsDetailViewController *controller =
		[[TGStarsDetailViewController alloc] initWithTitle:title pairs:pairs comment:description];
	if (self.explicitNavigationController)
		controller.retainedHost = self;
	TDPaymentFormTypeStars *stars = [form.type isKindOfClass:TDPaymentFormTypeStars.class] ? (TDPaymentFormTypeStars *)form.type : nil;
	TDPaymentFormTypeRegular *regular = [form.type isKindOfClass:TDPaymentFormTypeRegular.class] ? (TDPaymentFormTypeRegular *)form.type : nil;
	if (stars) {
		NSDictionary *payAction = [self payWithStarsActionForForm:form invoice:invoice price:stars.starCount controller:controller];
		[controller setActions:@[ payAction ]];
		controller.actionsComment = TGStr_Stars_Invoice_ExpiresPaySoonAfterOpening();
	} else {
		NSString *providerUrl = TGPayHostedPageURL(regular.paymentProvider);
		if (providerUrl) {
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

- (NSDictionary *)payWithHostedPageActionForForm:(TDPaymentForm *)form
											 url:(NSString *)url
									  controller:(TGStarsDetailViewController *)controller {
	__weak TGStarsDetailViewController *weakController = controller;
	NSArray *pairs = [self pairsForPaymentForm:form];
	NSArray *first = pairs.firstObject;
	NSString *priceLabel = first.count > 1 ? first[1] : nil;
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
	TDInputInvoice *invoice = [[TDInputInvoiceName alloc] initWithName:name];
	[TGStarsService paymentFormWithInputInvoice:invoice theme:nil completion:^(TDPaymentForm *form, TDError *error) {
		if (error != nil)
			return;
		TGStarsViewController *host = [[TGStarsViewController alloc] init];
		host.explicitNavigationController = nav;
		[host pushPaymentForm:form invoice:invoice intoNavigation:nav];
	}];
}

+ (void)presentInvoiceForMessage:(int64_t)messageId
							chat:(int64_t)chatId
			  fromViewController:(UIViewController *)presenter {
	UINavigationController *nav = presenter.navigationController;
	if (!nav)
		return;
	TDInputInvoice *invoice = [[TDInputInvoiceMessage alloc] initWithChatId:chatId messageId:messageId];
	[TGStarsService paymentFormWithInputInvoice:invoice theme:nil completion:^(TDPaymentForm *form, TDError *error) {
		if (error != nil) {
			NSString *message = TGFriendlyErrorText(error.message, TGStr_Chat_ErrorInvoiceNotFound());
			TGAlertView *alert = [[TGAlertView alloc] initWithTitle:TGStr_Error_Invoice_Open()
															message:message
												  cancelButtonTitle:nil
													  okButtonTitle:TGStr_Common_OK()
													completionBlock:nil];
			[alert show];
			return;
		}
		TGStarsViewController *host = [[TGStarsViewController alloc] init];
		host.explicitNavigationController = nav;
		[host pushPaymentForm:form invoice:invoice intoNavigation:nav];
	}];
}

+ (void)presentReceiptForMessage:(int64_t)messageId
							chat:(int64_t)chatId
			  fromViewController:(UIViewController *)presenter {
	UINavigationController *nav = presenter.navigationController;
	if (!nav)
		return;
	[TGStarsService paymentReceiptWithChatId:chatId messageId:messageId completion:^(TDPaymentReceipt *receipt, TDError *error) {
		if (error != nil) {
			NSString *message = TGStr_Stars_TheReceiptIsNotAvailable();
			TGAlertView *alert = [[TGAlertView alloc] initWithTitle:TGStr_Error_Invoice_Receipt()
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
						 [TGStarsService unlockPaidMediaInMessage:messageId
														   inChat:chatId
														   starCount:starCount
													   completion:^(TDError *error) {
														   [TGPendingPaidMediaUnlocks removeObject:key];
														   if (error == nil)
															   return;
														   NSString *message = TGStr_Stars_MediaCouldNotBeUnlocked();
														   TGAlertView *alert = [[TGAlertView alloc] initWithTitle:TGStr_Error_Invoice_Unlock()
																										   message:message
																								 cancelButtonTitle:nil
																									 okButtonTitle:TGStr_Common_OK()
																								   completionBlock:nil];
														   [alert show];
													   }];
					 }];
}

- (NSArray *)pairsForReceipt:(TDPaymentReceipt *)receipt {
	TDPaymentReceiptTypeStars *stars = [receipt.type isKindOfClass:TDPaymentReceiptTypeStars.class] ? (TDPaymentReceiptTypeStars *)receipt.type : nil;
	TDPaymentReceiptTypeRegular *regular = [receipt.type isKindOfClass:TDPaymentReceiptTypeRegular.class] ? (TDPaymentReceiptTypeRegular *)receipt.type : nil;
	TDInvoice *invoice = regular.invoice;
	NSMutableArray *pairs = TGStarsInvoicePricePairs(self, stars != nil, stars.starCount, invoice.currency, TGPayPartsTotal(invoice.priceParts) + regular.tipAmount, invoice.priceParts);
	if (receipt.date > 0)
		[pairs addObject:@[ TGStr_Stars_Transaction_Date(), [TGDateUtils stringForFullDateAndTime:receipt.date] ]];
	if (regular.credentialsTitle.length)
		[pairs addObject:@[ TGStr_Stars_Invoice_PaidWith(), regular.credentialsTitle ]];
	if (regular.shippingOption.title.length)
		[pairs addObject:@[ TGStr_Checkout_ShippingMethod(), regular.shippingOption.title ]];
	NSArray *seller = TGStarsSellerPair(receipt.sellerBotUserId);
	if (seller)
		[pairs addObject:seller];
	if (stars.transactionId.length)
		[pairs addObject:@[ TGStr_Stars_Transaction_Id(), stars.transactionId ]];
	return pairs;
}

- (void)pushReceipt:(TDPaymentReceipt *)receipt intoNavigation:(UINavigationController *)nav {
	NSString *title = receipt.productInfo.title;
	if (!title.length)
		title = TGStr_Checkout_Receipt_Title();
	NSString *description = receipt.productInfo.descriptionValue.text;
	if (!description.length)
		description = nil;
	NSArray *pairs = [self pairsForReceipt:receipt];
	TGStarsDetailViewController *controller =
		[[TGStarsDetailViewController alloc] initWithTitle:title pairs:pairs comment:description];
	if (self.explicitNavigationController)
		controller.retainedHost = self;
	[nav pushViewController:controller animated:YES];
}

@end
