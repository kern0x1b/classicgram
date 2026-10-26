#import <Foundation/Foundation.h>

@class TGStoryViewersItem;

@interface TGStoryViewersPresenter : NSObject

- (TGStoryViewersItem *)itemAtRow:(NSInteger)row;
- (void)updateWithRows:(NSArray *)rows;

@end
