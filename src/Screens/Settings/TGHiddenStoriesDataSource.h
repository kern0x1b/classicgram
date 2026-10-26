#import <Foundation/Foundation.h>
#import "TGHiddenStoriesScreen.h"

@interface TGHiddenStoriesDataSource : NSObject <TGHiddenStoriesScreenSource>

@property (nonatomic, strong) NSMutableArray *posters;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, copy) dispatch_block_t onUnhideFailed;

@end
