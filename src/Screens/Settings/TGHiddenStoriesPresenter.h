#import <Foundation/Foundation.h>

@class TGHiddenStoriesItem;

@interface TGHiddenStoriesPresenter : NSObject

- (TGHiddenStoriesItem *)itemAtRow:(NSInteger)row;
- (void)updateWithPosters:(NSArray *)posters;

@end
