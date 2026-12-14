#import "TGPaidReactorsViewController.h"
#import "TGPaidReactorsListBridge.h"
#import "TGPaidReactorsModels.h"
#import "TGPaidReactors.h"
#import "TGReactionService.h"
#import "TGStrings.h"

@interface TGPaidReactorsViewController () <TGPaidReactorsListHandler> {
	int64_t _chatId;
	int64_t _messageId;
}

@property (nonatomic, strong) TGPaidReactorsListBridge *list;

@end

@implementation TGPaidReactorsViewController

- (id)initWithMessage:(int64_t)messageId chatId:(int64_t)chatId {
	TGPaidReactorsListBridge *list = [[TGPaidReactorsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self == nil)
		return nil;
	_list = list;
	list.handler = self;
	_messageId = messageId;
	_chatId = chatId;
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGPaidReactorsModels *container, NSError *error))completion {
	[TGReactionService paidReactorsForMessage:_messageId
									   inChat:_chatId
								   completion:^(NSArray *reactors) {
									   TGPaidReactorsModels *container = [[TGPaidReactorsModels alloc] init];
									   container.models = TGPaidReactorsRanked(reactors);
									   completion(container, nil);
								   }];
}

- (void)close {
	if ([self respondsToSelector:@selector(dismissViewControllerAnimated:completion:)])
		[self dismissViewControllerAnimated:YES completion:nil];
	else
		[self dismissModalViewControllerAnimated:YES];
}

- (NSString *)reactorsTitle {
	NSInteger total = TGPaidReactorsTotalStars(self.list.models);
	return total > 0
		? TGPaidReactorsStarText(total)
		: TGStr_Reactions_TopPaidReactors();
}

@end
