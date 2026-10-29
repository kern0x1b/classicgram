#import "TGInviteLinksViewController.h"
#import "TGInviteLinksScreen.h"
#import "TGInviteLinksViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGInviteLinkService.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGTableRow.h"
#import "TGIcons.h"
#import "TGStringTruncation.h"
#import "TDLib.h"

@interface TGInviteLinksViewController () <TGInviteLinksScreenSource>
@end

@implementation TGInviteLinksViewController

- (instancetype)initWithChatId:(int64_t)chatId {
	__block __weak TGInviteLinksViewController *source = nil;
	self = [super initWithBuilder:^{ return TGInviteLinksScreenBuild(source); } style:TGInviteLinksScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];

	__weak typeof(self) weakSelf = self;
	self.pendingJoinRequestsObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGChatPendingJoinRequestsDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					TGInviteLinksViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					if (![note.object isEqual:@(strongSelf.chatId)])
						return;
					[strongSelf reload];
				}];
}

- (void)dealloc {
	if (_pendingJoinRequestsObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_pendingJoinRequestsObserverToken];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	if (self.currentActionSheet) {
		TGActionSheet *sheet = self.currentActionSheet;
		[sheet dismissWithClickedButtonIndex:sheet.cancelButtonIndex animated:NO];
		self.currentActionSheet = nil;
	}
	if (self.createSheet) {
		[self.createSheet dismissWithClickedButtonIndex:self.createSheet.cancelButtonIndex
											   animated:NO];
		self.createSheet = nil;
	}
}

- (BOOL)hasRequests {
	return self.requests.count > 0;
}

- (BOOL)hasLinks {
	return self.canManage || self.links.count > 0;
}

- (BOOL)hasRevokedLinks {
	return self.revokedLinks.count > 0;
}

- (void)createTapped {
	[self createLink];
}

- (UIView *)sheetHostView {
	if (self.navigationController.view)
		return self.navigationController.view;
	return self.view;
}

- (void)stepFinishedWithFailure:(BOOL)failure {
	if (failure)
		self.failed = YES;
	if (self.outstanding > 0)
		self.outstanding -= 1;
	if (self.outstanding > 0)
		return;
	self.loaded = YES;
	[self refreshScreen];
}

- (NSArray<TDChatInviteLink *> *)secondaryLinksFrom:(NSArray<TDChatInviteLink *> *)links {
	NSMutableArray *result = [NSMutableArray array];
	for (TDChatInviteLink *link in links) {
		if (link.isPrimary)
			continue;
		[result addObject:link];
	}
	return result;
}

- (NSString *)initialsForName:(NSString *)name {
	NSArray *parts = [name componentsSeparatedByString:@" "];
	NSMutableString *initials = [NSMutableString string];
	for (NSString *part in parts) {
		if (!part.length)
			continue;
		[initials appendString:[TGSafeFirstCharacter(part) uppercaseString]];
		if (initials.length >= 2)
			break;
	}
	return initials.length ? initials : @"?";
}

- (NSArray *)primaryRows {
	if (!self.primaryLink.length)
		return @[];
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow actionRowWithIdentifier:@"primary"
											title:[self shortLink:self.primaryLink]
										  enabled:YES
										   action:^{ [weakSelf showSheetForPrimaryLink]; }] ];
}

- (NSArray *)requestRows {
	__weak typeof(self) weakSelf = self;
	BOOL canManage = self.canManage;
	NSMutableArray *rows = [NSMutableArray array];
	[self.requests enumerateObjectsUsingBlock:^(TDChatJoinRequest *request, NSUInteger index, BOOL *stop) {
		NSString *name = [[TGClient shared] nameForUserId:request.userId];
		if (!name.length)
			name = TGStr_Contacts_UnknownName();
		UIImage *avatar = [TGIcons avatarWithInitials:[weakSelf initialsForName:name]
												 size:30
											 colourId:request.userId];
		dispatch_block_t action = nil;
		if (canManage)
			action = ^{ [weakSelf showSheetForRequest:request]; };
		NSString *identifier = [NSString stringWithFormat:@"request.%lu", (unsigned long)index];
		[rows addObject:[TGTableRow imageRowWithIdentifier:identifier
													  title:name
												   subtitle:[weakSelf subtitleForRequest:request]
													  image:avatar
													 action:action]];
	}];
	if ([self canLoadMoreRequests]) {
		NSInteger remaining = self.requestTotal - (NSInteger)self.requests.count;
		NSString *title = self.loadingMoreRequests
			? TGStr_Channel_NotificationLoading()
			: TGStr_InviteLink_ShowMoreRequestsWithCount(remaining);
		[rows addObject:[TGTableRow actionRowWithIdentifier:@"requests.more"
													  title:title
													enabled:YES
													 action:^{ [weakSelf loadMoreRequests]; }]];
	}
	return rows;
}

- (TGTableRow *)linkRowWithIdentifier:(NSString *)identifier link:(TDChatInviteLink *)link revoked:(BOOL)revoked {
	__weak typeof(self) weakSelf = self;
	TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
													   title:[self titleForLink:link]
													subtitle:[self subtitleForLink:link revoked:revoked]
													  action:^{ [weakSelf showSheetForLink:link revoked:revoked]; }];
	if (!self.canManage)
		return row;
	if (revoked) {
		row.removeTitle = TGStr_InviteLink_ContextDelete();
		row.removeAction = ^{ [weakSelf deleteRevokedLink:link]; };
	} else {
		row.removeTitle = TGStr_InviteLink_ContextRevoke();
		row.removeAction = ^{ [weakSelf revokeLink:link]; };
	}
	return row;
}

- (NSArray *)linkRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.links enumerateObjectsUsingBlock:^(TDChatInviteLink *link, NSUInteger index, BOOL *stop) {
		NSString *identifier = [NSString stringWithFormat:@"link.%lu", (unsigned long)index];
		[rows addObject:[weakSelf linkRowWithIdentifier:identifier link:link revoked:NO]];
	}];
	if (self.canManage)
		[rows addObject:[TGTableRow actionRowWithIdentifier:@"links.create"
													  title:TGStr_InviteLink_Create()
													enabled:YES
													 action:^{ [weakSelf createLink]; }]];
	return rows;
}

- (NSArray *)revokedRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.revokedLinks enumerateObjectsUsingBlock:^(TDChatInviteLink *link, NSUInteger index, BOOL *stop) {
		NSString *identifier = [NSString stringWithFormat:@"revoked.%lu", (unsigned long)index];
		[rows addObject:[weakSelf linkRowWithIdentifier:identifier link:link revoked:YES]];
	}];
	if (self.canManage)
		[rows addObject:[TGTableRow destructiveRowWithIdentifier:@"revoked.delete_all"
														   title:TGStr_InviteLink_DeleteAllRevokedLinks()
														 enabled:YES
														  action:^{ [weakSelf confirmDeleteAllRevoked]; }]];
	return rows;
}

#pragma mark - headers and footers

- (NSString *)requestsHeader {
	NSString *base = TGStr_MemberRequests_Title();
	return self.requestTotal > (NSInteger)self.requests.count
		? [NSString stringWithFormat:@"%@ (%d)", base, (int)self.requestTotal]
		: base;
}

- (NSString *)primaryFooter {
	if (!self.loaded)
		return TGStr_Channel_NotificationLoading();
	if (self.failed)
		return TGStr_InviteLink_LoadFailedFooter();
	if (!self.primaryLink.length)
		return TGStr_InviteLink_NoLinkFooter();
	if (!self.canManage)
		return TGStr_InviteLink_PrimaryFooterViewOnly();
	return TGStr_InviteLink_PrimaryFooterManage();
}

- (NSString *)requestsFooter {
	return self.canManage
		? TGStr_InviteLink_RequestsFooterManage()
		: TGStr_InviteLink_RequestsFooterViewOnly();
}

- (NSString *)linksFooter {
	if (!self.loaded)
		return nil;
	if (!self.canManage)
		return self.links.count ? TGStr_InviteLink_LinksFooterViewOnly() : nil;
	if (!self.links.count)
		return TGStr_InviteLink_NoAdditionalLinksFooter();
	return TGStr_InviteLink_LinksFooterManage();
}

@end
