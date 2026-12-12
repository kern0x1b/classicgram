#import "TGMessageStatisticsViewController.h"
#import "TGMessageStatisticsListBridge.h"
#import "TGStatisticsGraphBuilder.h"
#import "TGStatisticsGraphRowModel.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGProfileService.h"
#import "TGStrings.h"

@interface TGMessageStatisticsViewController () <TGMessageStatisticsListHandler>

@property (nonatomic, strong) TGMessageStatisticsListBridge *list;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, copy) NSString *failureText;

@end

@implementation TGMessageStatisticsViewController

- (instancetype)init {
	TGMessageStatisticsListBridge *list = [[TGMessageStatisticsListBridge alloc] init];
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
	[TGProfileService statisticsForMessage:self.messageId
									inChat:self.chatId
									isDark:NO
								completion:^(NSArray *graphs, TDError *error) {
									TGMessageStatisticsViewController *strongSelf = weakSelf;
									if (!strongSelf)
										return;
									NSArray *list = [graphs isKindOfClass:[NSArray class]] ? graphs : @[];
									if (error || !list.count) {
										[strongSelf finishWithFailure:TGStr_Stats_Graph_LoadFailed() completion:completion];
										return;
									}
									NSArray *rows = [TGStatisticsGraphBuilder rowsForGraphs:list];
									[TGStatisticsGraphBuilder resolveRows:rows
															   withLoader:^(NSString *token, void (^done)(TDStatisticalGraph *, TDError *)) {
																   [TGProfileService statisticalGraphForChat:strongSelf.chatId
																									   token:token
																									 zoomAtX:0
																								  completion:^(TDStatisticalGraph *loaded, TDError *loadError) {
																									  done(loaded, loadError);
																								  }];
															   }
															   completion:^{
																   strongSelf.loaded = YES;
																   strongSelf.failureText = nil;
																   completion(rows, nil);
															   }];
								}];
}

- (void)finishWithFailure:(NSString *)text completion:(void (^)(NSArray *models, NSError *error))completion {
	self.loaded = YES;
	self.failureText = text;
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

@end
