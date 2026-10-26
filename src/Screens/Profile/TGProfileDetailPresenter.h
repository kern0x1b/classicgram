#import <Foundation/Foundation.h>

@class TGProfileDetailItem;

@interface TGProfileDetailPresenter : NSObject

- (TGProfileDetailItem *)itemAtRow:(NSInteger)row;

- (void)updateDetails:(NSArray *)details isSongPlaying:(BOOL)isSongPlaying;

@end
