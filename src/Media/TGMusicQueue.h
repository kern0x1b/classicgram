#import <Foundation/Foundation.h>
#import "TGMusicPlayer.h"

@interface TGMusicQueue : NSObject

@property (nonatomic, readonly) NSArray *tracks;
@property (nonatomic, readonly) NSInteger index;
@property (nonatomic, readonly) NSDictionary *currentTrack;
@property (nonatomic, assign) BOOL shuffleEnabled;
@property (nonatomic, assign) TGMusicRepeatMode repeatMode;

- (void)setTracks:(NSArray *)tracks index:(NSInteger)index;
- (void)clear;
- (void)selectIndex:(NSInteger)index;
- (NSInteger)indexAfterCurrentWrapping:(BOOL)wrapping;
- (BOOL)hasNext;
- (BOOL)hasPrevious;

@end
