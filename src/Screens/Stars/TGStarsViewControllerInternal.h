#import "TGStarsAction.h"
#import <UIKit/UIKit.h>
#import "TGStarsViewController.h"
#import "TGStarsListViewController.h"
#import "TGStarsDetailViewController.h"
#import "TGActionSheet.h"
#import "TGStarsDerivation.h"

@class TDError;
@class TDStarPaymentOption;
@class TDStarPaymentOptions;

@class TDAvailableGift;
@class TDGiftCollection;
@class TDReceivedGift;
@class TDConnectedAffiliateProgram;
@class TDFoundAffiliateProgram;
@class TDStarSubscription;
@class TDStarTransaction;
@class TDPaymentForm;
@class TDPaymentReceipt;
@class TDInputInvoice;
@class TDTransactionDirection;
@class TDUser;

enum {
	TGStarsGiftToolCatalogue = 0,
	TGStarsGiftToolCollections,
	TGStarsGiftToolSettings,
	TGStarsGiftToolChannelGifts
};

enum {
	TGStarsMoreStarPacks = 0,
	TGStarsMoreIncoming,
	TGStarsMoreOutgoing,
	TGStarsMorePaidMessages,
	TGStarsMoreAffiliatePrograms,
	TGStarsMoreClearPaymentInfo
};

@interface TGStarsViewController ()
@property (nonatomic, strong) NSMutableArray<TDStarSubscription *> *subscriptions;
@property (nonatomic, assign) BOOL subscriptionsLoaded;
@property (nonatomic, assign) BOOL subscriptionsLoading;
@property (nonatomic, strong) NSMutableArray<TDStarTransaction *> *transactions;
@property (nonatomic, strong) NSMutableArray *gifts;
@property (nonatomic, strong) NSString *transactionsOffset;
@property (nonatomic, strong) NSString *giftsOffset;
@property (nonatomic, assign) BOOL transactionsLoaded;
@property (nonatomic, assign) BOOL transactionsFailed;
@property (nonatomic, assign) BOOL transactionsLoading;
@property (nonatomic, assign) BOOL giftsLoaded;
@property (nonatomic, assign) BOOL giftsLoading;
@property (nonatomic, assign) BOOL balanceKnown;
@property (nonatomic, assign) long long balance;
@property (nonatomic, assign) long long balanceNanos;
@property (nonatomic, strong) id starBalanceObserverToken;
@property (nonatomic, assign) NSInteger giftTotal;
@property (nonatomic, assign) NSUInteger reloadEpoch;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, assign) BOOL cataloguePushed;
@property (nonatomic, assign) BOOL starPacksPushed;
@property (nonatomic, weak) UINavigationController *explicitNavigationController;
@end

extern const NSInteger kStarsPageSize;
extern const NSInteger kStarsGiftPageSize;
extern const NSInteger kStarsGiftCollectionNameMaxLength;

NSDictionary *TGStarsRow(NSString *title,
	NSString *subtitle,
	NSString *value,
	void (^block)(void));
NSDictionary *TGStarsBadgeRow(NSString *title,
	NSString *badgeText,
	NSString *detailText,
	void (^block)(void));

@interface TGStarsViewController (Private)

- (void)pushGiftsOfChat:(int64_t)chatId;

- (void)pushChannelGifts;

- (void)loadTransactionsInto:(TGStarsListViewController *)list
				   direction:(TDTransactionDirection *)direction
					  offset:(NSString *)offset;

- (void)pushTransactionsWithDirection:(TDTransactionDirection *)direction title:(NSString *)title;

- (void)pushUpgradePreviewForGiftId:(long long)giftId title:(NSString *)title;

- (void)pushResaleListingsForGiftId:(long long)giftId title:(NSString *)title;

- (void)confirmBuyResoldGiftNamed:(NSString *)name price:(long long)price;

- (void)loadResaleListingsInto:(TGStarsListViewController *)list
						giftId:(long long)giftId
						offset:(NSString *)offset;

- (void)sendCatalogueGift:(TDAvailableGift *)gift
				   toUser:(int64_t)userId
					 name:(NSString *)name
					 anchor:(CGRect)anchor;

- (void)continueSendCatalogueGift:(TDAvailableGift *)gift
						   toUser:(int64_t)userId
							 name:(NSString *)name
					 anchor:(CGRect)anchor;

- (void)sendCatalogueGift:(TDAvailableGift *)gift toChat:(int64_t)chatId anchor:(CGRect)anchor;

- (void)continueSendCatalogueGift:(TDAvailableGift *)gift toChat:(int64_t)chatId anchor:(CGRect)anchor;

- (NSArray *)pairsForCatalogueGift:(TDAvailableGift *)gift;

- (NSDictionary *)catalogueSendToContactActionForGift:(TDAvailableGift *)gift detail:(TGStarsDetailViewController *)detail;

- (NSDictionary *)catalogueSendToChannelActionForGift:(TDAvailableGift *)gift detail:(TGStarsDetailViewController *)detail;

- (NSDictionary *)catalogueUpgradePreviewActionForGiftId:(long long)giftId
												   title:(NSString *)title;

- (NSDictionary *)catalogueResaleActionForGiftId:(long long)giftId
										   title:(NSString *)title
										   count:(NSInteger)resaleCount;

- (void)pushCatalogueGift:(TDAvailableGift *)gift;

- (void)pushGiftCatalogue;

- (void)pushGiftsOfCollection:(int32_t)collectionId name:(NSString *)name all:(NSArray *)allCollections;

- (void)loadCollectionGiftsPage:(NSString *)offset
					   collectionId:(int32_t)collectionId
							   list:(TGStarsListViewController *)list
						 allGiftIds:(NSMutableArray *)allGiftIds;

- (void)showSheetForCollectionGift:(TDReceivedGift *)gift
					  collectionId:(int32_t)collectionId
						allGiftIds:(NSArray *)allGiftIds
							anchor:(CGRect)anchor;

- (void)pushGiftPickerForCollection:(int32_t)collectionId;

- (NSDictionary *)collectionOpenActionForId:(int32_t)collectionId name:(NSString *)name all:(NSArray *)allCollections;

- (NSDictionary *)collectionAddGiftActionForId:(int32_t)collectionId;

- (NSDictionary *)collectionRenameActionForId:(int32_t)collectionId
								   controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)collectionMoveToTopActionForId:(int32_t)collectionId
											 all:(NSArray *)allCollections;

- (NSDictionary *)collectionDeleteActionForId:(int32_t)collectionId;

- (void)pushCollection:(TDGiftCollection *)collection all:(NSArray *)allCollections;

- (void)showCollectionLimitReachedAlert;

- (NSDictionary *)newCollectionRowForList:(TGStarsListViewController *)list count:(NSInteger)count;

- (void)fillCollectionsList:(TGStarsListViewController *)list;

- (void)pushGiftCollections;

- (void)pushCollectionPickerForGift:(NSString *)giftId;

- (void)configureGiftSettings:(TGStarsDetailViewController *)controller
					 settings:(TDGiftSettings *)settings;

- (void)pushGiftSettings;

- (NSArray *)pairsForPaymentForm:(TDPaymentForm *)form;

- (NSDictionary *)payWithStarsActionForForm:(TDPaymentForm *)form
									  invoice:(TDInputInvoice *)invoice
										price:(long long)price
								   controller:(TGStarsDetailViewController *)controller;

- (void)pushPaymentForm:(TDPaymentForm *)form
				invoice:(TDInputInvoice *)invoice
		 intoNavigation:(UINavigationController *)nav;

- (NSDictionary *)payWithHostedPageActionForForm:(TDPaymentForm *)form
											 url:(NSString *)url
									  controller:(TGStarsDetailViewController *)controller;

+ (void)presentInvoiceForMessage:(int64_t)messageId
							chat:(int64_t)chatId
			  fromViewController:(UIViewController *)presenter;

+ (void)presentReceiptForMessage:(int64_t)messageId
							chat:(int64_t)chatId
			  fromViewController:(UIViewController *)presenter;

+ (void)presentPaidMediaUnlockForMessage:(int64_t)messageId
									chat:(int64_t)chatId
							   starCount:(long long)starCount
					  fromViewController:(UIViewController *)presenter;

- (NSArray *)pairsForReceipt:(TDPaymentReceipt *)receipt;

- (void)pushReceipt:(TDPaymentReceipt *)receipt intoNavigation:(UINavigationController *)nav;

- (void)editPaidMessagePrice;

- (void)allowFreeMessagesFromUser:(int64_t)userId
							 name:(NSString *)name
							stars:(long long)stars
						   refund:(BOOL)refund;

- (void)pushPaidMessageDetailForUser:(int64_t)userId name:(NSString *)name;

- (void)pushPaidMessages;

- (void)pushAffiliatePrograms;

- (void)reloadAffiliateProgramsInto:(TGStarsListViewController *)list;

- (NSString *)affiliateBotName:(int64_t)botUserId;

- (NSString *)affiliateDurationText:(NSInteger)months;

- (NSDictionary *)connectedAffiliateRow:(TDConnectedAffiliateProgram *)program;

- (NSDictionary *)suggestedAffiliateRow:(TDFoundAffiliateProgram *)found;

- (void)pushConnectedAffiliateDetail:(TDConnectedAffiliateProgram *)program;

- (void)disconnectAffiliate:(NSString *)url controller:(TGStarsDetailViewController *)controller;

- (void)pushSuggestedAffiliateDetail:(TDFoundAffiliateProgram *)found;

- (void)connectAffiliateProgram:(int64_t)botUserId controller:(TGStarsDetailViewController *)controller;

- (void)clearSavedPaymentInfo;

- (UIView *)sheetHostView;

- (void)showMessage:(NSString *)message;

- (void)finishSimpleAction:(BOOL)success failure:(NSString *)failureMessage;

- (void)proceedIfEnoughStarsForPrice:(long long)price then:(void (^)(void))block;

- (void)promptWithTitle:(NSString *)title
				message:(NSString *)message
			placeholder:(NSString *)placeholder
				numeric:(BOOL)numeric
			  maxLength:(NSInteger)maxLength
			actionTitle:(NSString *)actionTitle
				handler:(void (^)(NSString *text))handler;

- (void)promptForPasswordWithTitle:(NSString *)title
						   message:(NSString *)message
					   actionTitle:(NSString *)actionTitle
						   handler:(void (^)(NSString *password))handler;

- (NSString *)nameFromUser:(TDUser *)user;

- (void)pickUserWithTitle:(NSString *)title
				  handler:(void (^)(int64_t userId, NSString *name))handler;

- (void)pickChatWithHandler:(void (^)(int64_t chatId))handler;

- (NSString *)priceTextForOption:(TDStarPaymentOption *)option;

- (void)fillList:(TGStarsListViewController *)list withResult:(TDStarPaymentOptions *)result error:(TDError *)error;

- (void)pushStarPacksForUser:(int64_t)userId name:(NSString *)name;

- (void)pushStarPacks;

- (NSArray *)pairsForTransaction:(TDStarTransaction *)transaction;

- (void)pushTransactionDetails:(TDStarTransaction *)transaction;

- (void)finishAction:(TGStarsDetailViewController *)controller
			 success:(BOOL)success
			 failure:(NSString *)failureMessage;

- (void)confirmWithTitle:(NSString *)title
				 message:(NSString *)message
				  action:(NSString *)actionTitle
				   block:(void (^)(void))block;

- (void)promptGiftMessageAndPrivacyWithAnchor:(CGRect)anchor completion:(void (^)(NSString *text, BOOL isPrivate))completion;
- (void)promptGiftPrivacyForText:(NSString *)text
							  anchor:(CGRect)anchor
					  completion:(void (^)(NSString *text, BOOL isPrivate))completion;

- (NSDictionary *)giftVisibilityActionForGift:(TDReceivedGift *)gift
									   giftId:(NSString *)giftId
								   controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)giftPinActionForGift:(TDReceivedGift *)gift
								giftId:(NSString *)giftId
							controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)giftCollectionActionForGiftId:(NSString *)giftId;

- (NSDictionary *)giftTransferActionForGiftId:(NSString *)giftId
										price:(long long)transferPrice
										 name:(NSString *)giftLabel
							  nextTransferDate:(long long)nextTransferDate
								   controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)giftConvertActionForGiftId:(NSString *)giftId
									   price:(long long)sell
										name:(NSString *)name
								  controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)giftUpgradeActionForGiftId:(NSString *)giftId
									   price:(long long)upgrade
							prepaidStarCount:(long long)prepaidStarCount
								  controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)giftResalePriceActionForGiftId:(NSString *)giftId
										   price:(long long)resale
									  controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)giftRemoveFromSaleActionForGiftId:(NSString *)giftId
										 controller:(TGStarsDetailViewController *)controller;

- (NSArray *)giftActionsFor:(TDReceivedGift *)gift
				 controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)giftUseColoursActionForId:(long long)coloursId
								 controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)giftWithdrawActionForGiftId:(NSString *)giftId
								   controller:(TGStarsDetailViewController *)controller;

- (void)askResalePriceForGift:(NSString *)giftId
				   controller:(TGStarsDetailViewController *)controller;

- (NSArray *)pairsForSubscription:(TDStarSubscription *)subscription;

- (NSDictionary *)subscriptionRejoinActionForId:(NSString *)subscriptionId
									 controller:(TGStarsDetailViewController *)controller;

- (NSDictionary *)subscriptionToggleActionForId:(NSString *)subscriptionId
									   canceled:(BOOL)canceled
									 controller:(TGStarsDetailViewController *)controller;

- (void)pushSubscriptionDetails:(TDStarSubscription *)subscription;

- (void)configureGiftDetail:(TGStarsDetailViewController *)controller
				   withGift:(TDReceivedGift *)gift;

- (void)refreshGiftDetail:(TGStarsDetailViewController *)controller
				   giftId:(NSString *)giftId;

- (void)pushGiftDetails:(TDReceivedGift *)gift channelGift:(BOOL)isChannelGift;

- (void)handleTransactionsTapAtRow:(NSInteger)row;

- (void)handleGiftsTapAtRow:(NSInteger)row;

- (void)handleGiftToolsTapAtRow:(NSInteger)row;

- (void)handleMoreTapAtRow:(NSInteger)row;

- (id)init;

- (void)viewDidLoad;

- (void)viewWillAppear:(BOOL)animated;

- (void)viewDidAppear:(BOOL)animated;

- (void)reloadTapped;

- (void)loadFirstPages;

- (void)loadSubscriptions;

- (void)loadMoreTransactions;

- (void)loadMoreGifts;

- (BOOL)hasMoreTransactions;

- (BOOL)hasMoreGifts;

- (NSString *)formattedNumber:(NSNumber *)value;

- (NSString *)starsText:(long long)stars signed:(BOOL)withSign;

- (NSString *)starsText:(long long)stars nanos:(long long)nanos signed:(BOOL)withSign;

- (NSString *)dayTextFromValue:(NSNumber *)value;

- (NSString *)dateTextFromValue:(NSNumber *)value;

- (NSString *)counterpartyForTransaction:(TDStarTransaction *)transaction;

- (NSString *)subtitleForTransaction:(TDStarTransaction *)transaction;

- (NSString *)senderNameForGift:(TDReceivedGift *)gift;

- (NSString *)initialsForName:(NSString *)name;

- (NSString *)periodTextForSeconds:(long long)seconds;

- (NSString *)titleForSubscription:(TDStarSubscription *)subscription;

- (NSString *)subtitleForSubscription:(TDStarSubscription *)subscription;

@end
