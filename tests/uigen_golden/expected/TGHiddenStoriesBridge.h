#import <Foundation/Foundation.h>
#import "TGHiddenStoriesContent.h"

@protocol TGHiddenStoriesItem <NSObject>

@property (nonatomic, readonly, assign) long long posterId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGHiddenStoriesBridge <NSObject>

- (TGHiddenStoriesContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)unhidePosterAt:(NSInteger)value;

@end
