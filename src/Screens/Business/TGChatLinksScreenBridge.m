#import "TGChatLinksScreenBridge.h"
#import "TGChatLinksContent.h"
#import "TGStrings.h"
#import "TDBusinessChatLink.h"
#import "TDError.h"

static const NSInteger kBusinessChatLinkDefaultLimit = 5;

@interface TGChatLinksRow : NSObject <TGChatLinksItem>

@property (nonatomic, copy) NSString *linkId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;

@end

@implementation TGChatLinksRow

@end

@implementation TGChatLinksScreenBridge

- (instancetype)init {
	self = [super init];
	if (self) {
		_links = @[];
		_linkLimit = kBusinessChatLinkDefaultLimit;
	}
	return self;
}

- (TGChatLinksContent *)content {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDBusinessChatLink *link in self.links)
		[rows addObject:[self rowForLink:link]];
	TGChatLinksContent *content = [[TGChatLinksContent alloc] init];
	content.isLoading = !self.loaded;
	content.loadFailed = self.loadFailed;
	content.linkRows = rows;
	return content;
}

- (TGChatLinksRow *)rowForLink:(TDBusinessChatLink *)link {
	NSString *address = link.link;
	NSString *title = link.title;
	NSString *text = link.text.text;
	NSInteger views = link.viewCount;
	NSString *clicksText = views == 0
		? TGStr_Business_Links_ItemNoClicks()
		: TGStr_Business_Links_ItemClickCount(views);
	TGChatLinksRow *row = [[TGChatLinksRow alloc] init];
	row.linkId = address;
	row.title = title.length ? title : address;
	row.subtitle = [NSString stringWithFormat:@"%@ · %@", text.length ? text : address, clicksText];
	return row;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	NSAssert(self.loader != nil, @"the chat links bridge needs a loader");
	__weak typeof(self) weakSelf = self;
	self.loader(^(NSArray<TDBusinessChatLink *> *links, TDError *error) {
		TGChatLinksScreenBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.links = links ? links : @[];
		completion(error != nil ? [NSError errorWithDomain:@"TGChatLinksScreenBridge" code:0 userInfo:nil] : nil);
	});
}

- (void)createLink {
	if (self.links.count >= (NSUInteger)self.linkLimit) {
		if (self.onLimitReached)
			self.onLimitReached();
		return;
	}
	if (self.onCreate)
		self.onCreate();
}

- (void)selectItem:(id<TGChatLinksItem>)item {
	NSUInteger index = [self.links indexOfObjectPassingTest:^BOOL(TDBusinessChatLink *link, NSUInteger idx, BOOL *stop) {
		return [link.link isEqualToString:item.linkId];
	}];
	if (index == NSNotFound)
		return;
	if (self.onLinkTapped)
		self.onLinkTapped((NSInteger)index);
}

- (void)deleteLinkAt:(NSInteger)value {
	if (value < 0 || (NSUInteger)value >= self.links.count)
		return;
	NSMutableArray *remaining = [self.links mutableCopy];
	TDBusinessChatLink *link = remaining[(NSUInteger)value];
	[remaining removeObjectAtIndex:(NSUInteger)value];
	self.links = remaining;
	if (self.onDelete)
		self.onDelete(link);
}

@end
