#import "TGPublicForwardsViewController.h"
#import "TGPublicForwardsScreen.h"
#import "TGClient+Channels.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMessageService.h"

static const NSInteger kPublicForwardsPageSize = 50;

@interface TGPublicForwardsViewController () <TGPublicForwardsScreenSource>
@property (nonatomic, strong) NSMutableArray *forwards;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) NSInteger forwardsGeneration;
@end

@implementation TGPublicForwardsViewController

- (instancetype)init {
	__block __weak TGPublicForwardsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGPublicForwardsScreenBuild(source); } style:TGPublicForwardsScreenStyle()];
	if (self) {
		source = self;
		self.forwards = [NSMutableArray array];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadFirstPage];
}

- (BOOL)isLoading {
	return self.loading;
}

- (BOOL)didFail {
	return self.failed;
}

- (BOOL)canLoadMore {
	return !self.loading && self.forwards.count > 0 && self.nextOffset.length > 0;
}

- (void)loadFirstPage {
	[self.forwards removeAllObjects];
	self.nextOffset = nil;
	self.failed = NO;
	self.forwardsGeneration++;
	[self requestPageAtOffset:@""];
}

- (void)loadMoreForwards {
	if (![self canLoadMore])
		return;
	[self requestPageAtOffset:self.nextOffset];
}

- (void)requestPageAtOffset:(NSString *)offset {
	self.loading = YES;
	NSInteger generation = self.forwardsGeneration;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGMessageService publicForwardsOfMessage:self.messageId
										inChat:self.chatId
										offset:offset
										 limit:kPublicForwardsPageSize
									completion:^(NSArray *forwards, NSString *nextOffset, TDError *error) {
										TGPublicForwardsViewController *strongSelf = weakSelf;
										if (!strongSelf || strongSelf.forwardsGeneration != generation)
											return;
										strongSelf.loading = NO;
										if (error) {
											strongSelf.failed = YES;
										} else {
											[strongSelf.forwards addObjectsFromArray:forwards];
											strongSelf.nextOffset = nextOffset;
										}
										[strongSelf refreshScreen];
									}];
}

- (NSArray *)forwardRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.forwards.count];
	[self.forwards enumerateObjectsUsingBlock:^(NSDictionary *forward, NSUInteger index, BOOL *stop) {
		NSString *title = [forward[@"title"] isKindOfClass:NSString.class] ? forward[@"title"] : nil;
		NSString *identifier = [NSString stringWithFormat:@"forward_%lu", (unsigned long)index];
		[rows addObject:[TGTableRow chatAvatarRowWithIdentifier:identifier
														  title:title.length ? title : TGStr_ChatList_UnnamedChat()
													   subtitle:TGStr_Stats_RecentPostViews([forward[@"views"] integerValue])
														 chatId:[forward[@"chatId"] longLongValue]
														 action:nil]];
	}];
	return rows;
}

@end
