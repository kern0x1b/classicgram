#import "TGConnectedWebsitesViewController.h"
#import "TGConnectedWebsitesListBridge.h"
#import "TGConnectedWebsitesModels.h"
#import "TGConnectedWebsiteFields.h"
#import "TGConnectedWebsitesItem.h"
#import "TGConnectedWebsitesItemBuilder.h"
#import "TGSessionsService.h"
#import "TGStrings.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TDLib.h"
#import "TGUserDisplayNameStore.h"

@interface TGConnectedWebsitesViewController () <TGConnectedWebsitesListHandler>
@property (nonatomic, strong) TGConnectedWebsitesListBridge *list;
@property (nonatomic, assign) NSUInteger loadGeneration;
@end

@implementation TGConnectedWebsitesViewController

- (instancetype)init {
	TGConnectedWebsitesListBridge *list = [[TGConnectedWebsitesListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
	}];
}

- (void)loadModelsWithCompletion:(void (^)(TGConnectedWebsitesModels *container, NSError *error))completion {
	self.loadGeneration++;
	NSUInteger generation = self.loadGeneration;
	__weak typeof(self) weakSelf = self;
	[TGSessionsService connectedWebsitesWithCompletion:^(NSArray<TDConnectedWebsite *> *websites, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || strongSelf.loadGeneration != generation)
			return;
		if (failed) {
			TGConnectedWebsitesModels *container = [[TGConnectedWebsitesModels alloc] init];
			container.models = @[];
			completion(container, [NSError errorWithDomain:@"TGConnectedWebsites" code:0 userInfo:nil]);
			return;
		}
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:websites.count];
		for (TDConnectedWebsite *site in websites) {
			NSString *botName = [TGUserDisplayNameStore nameForUserId:site.botUserId];
			[items addObject:[TGConnectedWebsitesItemBuilder itemFromSite:site botName:botName]];
		}
		TGConnectedWebsitesModels *container = [[TGConnectedWebsitesModels alloc] init];
		container.models = items;
		completion(container, nil);
	}];
}

- (NSString *)headerText {
	return TGConnectedWebsiteHeaderText(self.list.models.count);
}

- (NSString *)footerText {
	return TGConnectedWebsiteFooterText(self.list.loaded, self.list.loadFailed, self.list.models.count);
}

- (BOOL)hasWebsites {
	return self.list.models.count > 0;
}

- (void)disconnectSiteAt:(NSInteger)value {
	NSArray *items = self.list.models;
	if (value < 0 || (NSUInteger)value >= items.count)
		return;
	TGConnectedWebsitesItem *item = items[(NSUInteger)value];
	__weak typeof(self) weakSelf = self;
	[TGSessionsService disconnectWebsiteWithWebsiteId:item.siteId completion:^(TDOk *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (error)
			TGPrivacyComplain(TGStr_AuthSessions_WebsiteDisconnectFailed());
		[strongSelf reload];
	}];
}

- (void)disconnectAllWithCompletion:(void (^)(BOOL success))completion {
	__weak typeof(self) weakSelf = self;
	[TGSessionsService disconnectAllWebsitesWithCompletion:^(TDOk *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		BOOL ok = !error;
		[strongSelf reload];
		completion(ok);
	}];
}

@end
