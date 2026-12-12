#import "TGStoryStatisticsViewController.h"
#import "TGStoryStatisticsListBridge.h"
#import "TGStatisticsGraphBuilder.h"
#import "TGStatisticsGraphRowModel.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGStoryService.h"
#import "TGStrings.h"

@interface TGStoryStatisticsViewController () <TGStoryStatisticsListHandler>

@property (nonatomic, strong) TGStoryStatisticsListBridge *list;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, copy) NSString *failureText;
@property (nonatomic, assign) BOOL empty;

@end

@implementation TGStoryStatisticsViewController

- (instancetype)init {
	TGStoryStatisticsListBridge *list = [[TGStoryStatisticsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_list = list;
	list.handler = self;
	return self;
}

#pragma mark - list handler

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGStoryService statisticsForStory:self.storyId
								inChat:self.chatId
								isDark:NO
							completion:^(NSArray *graphs, TDError *error) {
								TGStoryStatisticsViewController *strongSelf = weakSelf;
								if (!strongSelf)
									return;
								if (error) {
									[strongSelf finishWithFailure:TGStr_Stats_LoadFailed() empty:NO completion:completion];
									return;
								}
								NSArray *list = [graphs isKindOfClass:[NSArray class]] ? graphs : @[];
								if (!list.count) {
									[strongSelf finishWithFailure:nil empty:YES completion:completion];
									return;
								}
								NSArray *rows = [TGStatisticsGraphBuilder rowsForGraphs:list];
								[TGStatisticsGraphBuilder resolveRows:rows
														   withLoader:^(NSString *token, void (^done)(TDStatisticalGraph *, TDError *)) {
															   [TGStoryService statisticalGraphForChat:strongSelf.chatId
																								 token:token
																							   zoomAtX:0
																							completion:^(TDStatisticalGraph *loaded, TDError *loadError) {
																								done(loaded, loadError);
																							}];
														   }
														   completion:^{
															   strongSelf.loaded = YES;
															   strongSelf.failureText = nil;
															   strongSelf.empty = NO;
															   completion(rows, nil);
														   }];
							}];
}

- (void)finishWithFailure:(NSString *)text empty:(BOOL)empty completion:(void (^)(NSArray *models, NSError *error))completion {
	self.loaded = YES;
	self.failureText = text;
	self.empty = empty;
	completion(@[], nil);
}

#pragma mark - derived

- (NSString *)loadError {
	return self.failureText ?: @"";
}

- (BOOL)loading {
	return !self.loaded;
}

- (BOOL)didFail {
	return self.failureText.length > 0;
}

- (BOOL)showEmpty {
	return self.loaded && self.empty;
}

@end
