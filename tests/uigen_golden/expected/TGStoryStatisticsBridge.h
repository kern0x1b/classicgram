#import <Foundation/Foundation.h>
#import "TGStoryStatisticsContent.h"

@protocol TGStoryStatisticsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isChart;
@property (nonatomic, readonly, assign) BOOL isError;
@property (nonatomic, readonly, assign) BOOL isTitle;
@property (nonatomic, readonly, copy) NSString *leftDate;
@property (nonatomic, readonly, strong) id points;
@property (nonatomic, readonly, copy) NSString *rightDate;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGStoryStatisticsBridge <NSObject>

- (TGStoryStatisticsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)loadError;
- (BOOL)loading;
- (BOOL)didFail;
- (BOOL)showEmpty;

@end
