#import <Foundation/Foundation.h>
#import "TGSimilarBotsScreen.h"

@interface TGSimilarBotsDataSource : NSObject <TGSimilarBotsScreenSource>

@property (nonatomic, copy) NSArray *bots;
@property (nonatomic, assign) NSInteger total;
@property (nonatomic, assign, getter=isLoading) BOOL loading;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, copy) void (^onPick)(NSDictionary *bot);

@end
