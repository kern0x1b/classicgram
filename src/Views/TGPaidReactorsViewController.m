#import "TGPaidReactorsViewController.h"
#import "TGPaidReactorsScreen.h"
#import "TGTableRow.h"
#import "TGReactionPickerViewInternal.h"
#import "TGPaidReactors.h"
#import "TGReactionService.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@interface TGPaidReactorsViewController () <TGPaidReactorsScreenSource> {
	int64_t _chatId;
	int64_t _messageId;
}

@property (nonatomic, strong) NSArray *rows;
@property (nonatomic, assign) BOOL loaded;

@end

@implementation TGPaidReactorsViewController

- (id)initWithMessage:(int64_t)messageId chatId:(int64_t)chatId {
	__block __weak TGPaidReactorsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGPaidReactorsScreenBuild(source); } style:TGPaidReactorsScreenStyle()];
	if (self == nil)
		return nil;
	source = self;

	_messageId = messageId;
	_chatId = chatId;
	_rows = @[];

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[TGReactionService paidReactorsForMessage:_messageId
									   inChat:_chatId
								   completion:^(NSArray *reactors) {
									   TGPaidReactorsViewController *strongSelf = weakSelf;
									   if (strongSelf == nil)
										   return;
									   strongSelf.rows = TGPaidReactorsRanked(reactors);
									   strongSelf.loaded = YES;
									   [strongSelf refreshScreen];
								   }];
}

- (void)close {
	if ([self respondsToSelector:@selector(dismissViewControllerAnimated:completion:)])
		[self dismissViewControllerAnimated:YES completion:nil];
	else
		[self dismissModalViewControllerAnimated:YES];
}

- (BOOL)isLoading {
	return !self.loaded;
}

- (NSString *)reactorsTitle {
	NSInteger total = TGPaidReactorsTotalStars(self.rows);
	return total > 0
		? TGPaidReactorsStarText(total)
		: TGStr_Reactions_TopPaidReactors();
}

- (NSArray *)reactorRows {
	NSMutableArray *result = [NSMutableArray array];
	[self.rows enumerateObjectsUsingBlock:^(NSDictionary *row, NSUInteger index, BOOL *stop) {
		NSString *name = [row objectForKey:@"name"];
		if (![name isKindOfClass:[NSString class]] || name.length == 0)
			name = TGStr_Reactions_UnknownReactor();
		NSString *stars = TGPaidReactorsStarText([[row objectForKey:@"stars"] integerValue]);
		int64_t senderId = [[row objectForKey:@"senderId"] longLongValue];
		NSString *identifier = [NSString stringWithFormat:@"reactor.%lu", (unsigned long)index];
		TGTableRow *tableRow = nil;
		if (senderId > 0)
			tableRow = [TGTableRow avatarRowWithIdentifier:identifier title:name subtitle:stars userId:senderId action:nil];
		else if (senderId < 0)
			tableRow = [TGTableRow chatAvatarRowWithIdentifier:identifier title:name subtitle:stars chatId:senderId action:nil];
		else
			tableRow = [TGTableRow subtitleRowWithIdentifier:identifier title:name subtitle:stars action:nil];
		[result addObject:tableRow];
	}];
	return result;
}

@end
