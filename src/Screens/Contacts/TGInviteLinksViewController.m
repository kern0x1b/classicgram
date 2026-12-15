#import "TGInviteLinksViewController.h"
#import "TGInviteLinksListBridge.h"
#import "TGInviteLinksModels.h"
#import "TGInviteLinksFields.h"
#import "TGInviteLinksViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGInviteLinkService.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGIcons.h"
#import "TGStringTruncation.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGContactsService.h"

typedef NS_ENUM(NSInteger, TGInviteLinksAction) {
	TGInviteLinksActionNone,
	TGInviteLinksActionMore,
	TGInviteLinksActionCreate,
};

@interface TGInviteLinksViewController () <TGInviteLinksListHandler>

@property (nonatomic, strong) TGInviteLinksListBridge *list;

- (NSDictionary *)rowWithKind:(NSString *)kind title:(NSString *)title subtitle:(NSString *)subtitle extra:(NSDictionary *)extra;
- (NSArray *)primaryRows;
- (NSArray *)requestRows;
- (NSArray *)linkRows;
- (NSArray *)revokedRows;

@end

@implementation TGInviteLinksViewController

- (instancetype)initWithChatId:(int64_t)chatId {
	TGInviteLinksListBridge *list = [[TGInviteLinksListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_chatId = chatId;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];

	__weak typeof(self) weakSelf = self;
	self.pendingJoinRequestsObserverToken = [TGChatPendingJoinRequestsDidChange observeOnMainQueue:^(TGChatPendingJoinRequestsDidChangePayload *payload) {
		TGInviteLinksViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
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
	[self refreshModels];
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

- (NSDictionary *)rowWithKind:(NSString *)kind title:(NSString *)title subtitle:(NSString *)subtitle extra:(NSDictionary *)extra {
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	row[@"kind"] = kind;
	if (title.length)
		row[@"title"] = title;
	if (subtitle.length)
		row[@"subtitle"] = subtitle;
	if (extra)
		[row addEntriesFromDictionary:extra];
	return row;
}

- (NSArray *)primaryRows {
	if (!self.primaryLink.length)
		return @[];
	return @[ [self rowWithKind:@"action"
						  title:[self shortLink:self.primaryLink]
					   subtitle:nil
						  extra:@{@"action": @"primary"}] ];
}

- (NSArray *)requestRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDChatJoinRequest *request in self.requests) {
		NSString *name = [TGContactsService nameForUserId:request.userId];
		if (!name.length)
			name = TGStr_Contacts_UnknownName();
		UIImage *avatar = [TGIcons avatarWithInitials:[self initialsForName:name]
												 size:30
											 colourId:request.userId];
		NSString *kind = self.canManage ? @"request" : @"requestPlain";
		[rows addObject:[self rowWithKind:kind
								   title:name
								subtitle:[self subtitleForRequest:request]
								   extra:@{@"image": avatar, @"request": request}]];
	}
	if ([self canLoadMoreRequests]) {
		NSInteger remaining = self.requestTotal - (NSInteger)self.requests.count;
		NSString *title = self.loadingMoreRequests
			? TGStr_Channel_NotificationLoading()
			: self.requestsMoreFailed
				? TGStr_InviteLink_MoreRequestsRetry()
				: TGStr_InviteLink_ShowMoreRequestsWithCount(remaining);
		[rows addObject:[self rowWithKind:@"action"
								   title:title
								subtitle:nil
								   extra:@{@"action": @(TGInviteLinksActionMore)}]];
	}
	return rows;
}

- (NSArray *)linkRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDChatInviteLink *link in self.links) {
		NSString *kind = self.canManage ? @"link" : @"linkPlain";
		[rows addObject:[self rowWithKind:kind
								   title:[self titleForLink:link]
								subtitle:[self subtitleForLink:link revoked:NO]
								   extra:@{@"link": link, @"revoked": @NO, @"removeTitle": TGStr_InviteLink_ContextRevoke()}]];
	}
	if (self.canManage)
		[rows addObject:[self rowWithKind:@"action"
								   title:TGStr_InviteLink_Create()
								subtitle:nil
								   extra:@{@"action": @(TGInviteLinksActionCreate)}]];
	return rows;
}

- (NSArray *)revokedRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDChatInviteLink *link in self.revokedLinks) {
		NSString *kind = self.canManage ? @"link" : @"linkPlain";
		[rows addObject:[self rowWithKind:kind
								   title:[self titleForLink:link]
								subtitle:[self subtitleForLink:link revoked:YES]
								   extra:@{@"link": link, @"revoked": @YES, @"removeTitle": TGStr_InviteLink_ContextDelete()}]];
	}
	if (self.canManage)
		[rows addObject:[self rowWithKind:@"destructive"
								   title:TGStr_InviteLink_DeleteAllRevokedLinks()
								subtitle:nil
								   extra:@{@"action": @"deleteAllRevoked"}]];
	return rows;
}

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

- (void)refreshModels {
	if (!self.isViewLoaded)
		return;
	self.list.primaryModels = [self primaryRows];
	self.list.requestsModels = [self requestRows];
	self.list.linksModels = [self linkRows];
	self.list.revokedModels = [self revokedRows];
	[self refreshScreen];
}

#pragma mark list handler

- (void)loadModelsWithCompletion:(void (^)(TGInviteLinksModels *container, NSError *error))completion {
	TGInviteLinksModels *container = [[TGInviteLinksModels alloc] init];
	container.primary = [self primaryRows];
	container.requests = [self requestRows];
	container.links = [self linkRows];
	container.revoked = [self revokedRows];
	completion(container, nil);
}

- (BOOL)canManageFlag {
	return self.canManage;
}

- (void)selectPrimaryModel:(NSDictionary *)model {
	[self showSheetForPrimaryLink];
}

- (void)removePrimaryModel:(NSDictionary *)model {
}

- (void)selectRequestsModel:(NSDictionary *)model {
	if (!self.canManage)
		return;
	switch ((TGInviteLinksAction)[model[@"action"] integerValue]) {
		case TGInviteLinksActionMore:
			[self loadMoreRequests];
			return;
		case TGInviteLinksActionNone:
		case TGInviteLinksActionCreate:
			break;
	}
	TDChatJoinRequest *request = model[@"request"];
	if (request)
		[self showSheetForRequest:request];
}

- (void)removeRequestsModel:(NSDictionary *)model {
}

- (void)selectLinksModel:(NSDictionary *)model {
	switch ((TGInviteLinksAction)[model[@"action"] integerValue]) {
		case TGInviteLinksActionCreate:
			[self createLink];
			return;
		case TGInviteLinksActionNone:
		case TGInviteLinksActionMore:
			break;
	}
	TDChatInviteLink *link = model[@"link"];
	if (link)
		[self showSheetForLink:link revoked:NO];
}

- (void)removeLinksModel:(NSDictionary *)model {
	TDChatInviteLink *link = model[@"link"];
	if (link)
		[self revokeLink:link];
}

- (void)selectRevokedModel:(NSDictionary *)model {
	if (TGInviteLinksRowIsDestructive(model)) {
		[self confirmDeleteAllRevoked];
		return;
	}
	TDChatInviteLink *link = model[@"link"];
	if (link)
		[self showSheetForLink:link revoked:YES];
}

- (void)removeRevokedModel:(NSDictionary *)model {
	TDChatInviteLink *link = model[@"link"];
	if (link)
		[self deleteRevokedLink:link];
}

@end
