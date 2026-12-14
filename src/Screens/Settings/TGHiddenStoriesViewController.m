#import "TDError.h"
#import "TGHiddenStoriesViewController.h"
#import "TGHiddenStoriesListBridge.h"
#import "TGHiddenStoriesModels.h"
#import "TGStoryService.h"
#import "TGStrings.h"
#import "TGAlertView.h"

@interface TGHiddenStoriesViewController () <TGHiddenStoriesListHandler>
@property (nonatomic, strong) TGHiddenStoriesListBridge *list;
@end

@implementation TGHiddenStoriesViewController

- (instancetype)init {
	TGHiddenStoriesListBridge *list = [[TGHiddenStoriesListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGHiddenStoriesModels *container, NSError *error))completion {
	[TGStoryService hiddenStoryPostersWithCompletion:^(NSArray *users, TDError *error) {
		if (error) {
			TGHiddenStoriesModels *container = [[TGHiddenStoriesModels alloc] init];
			completion(container, [NSError errorWithDomain:@"TGHiddenStories" code:error.code userInfo:nil]);
			return;
		}
		TGHiddenStoriesModels *container = [[TGHiddenStoriesModels alloc] init];
		container.models = users;
		completion(container, nil);
	}];
}

- (void)unhidePosterAt:(NSInteger)index {
	NSMutableArray *posters = [self.list.models mutableCopy];
	if (index < 0 || (NSUInteger)index >= posters.count)
		return;
	NSDictionary *poster = posters[(NSUInteger)index];
	id posterId = poster[@"id"];
	if (![posterId isKindOfClass:[NSNumber class]])
		return;
	BOOL posterIsChat = [poster[@"isChat"] boolValue];
	[posters removeObjectAtIndex:(NSUInteger)index];
	self.list.models = posters;
	__weak typeof(self) weakSelf = self;
	[TGStoryService setStorySender:[posterId longLongValue]
							isChat:posterIsChat
					 storiesHidden:NO
						completion:^(TDError *error) {
		if (error == nil)
			return;
		TGHiddenStoriesViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSMutableArray *restored = [strongSelf.list.models mutableCopy] ?: [NSMutableArray array];
		[restored insertObject:poster atIndex:MIN((NSUInteger)index, restored.count)];
		strongSelf.list.models = restored;
		[strongSelf refreshScreen];
		[[[TGAlertView alloc] initWithTitle:nil
									message:TGStr_Toast_CouldNotUnhideStories()
						  cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil
							completionBlock:nil] show];
	}];
}

@end
