#import <Foundation/Foundation.h>

@class TDError;

@interface TGMusicPlaylistLoader : NSObject

+ (NSDictionary *)trackFromMessage:(NSDictionary *)message chatId:(int64_t)chatId;
+ (NSDictionary *)track:(NSDictionary *)track namedInChat:(NSString *)chatTitle;

+ (void)loadTracksAroundMessageId:(int64_t)messageId
						   inChat:(int64_t)chatId
							voice:(BOOL)voice
						chatTitle:(NSString *)chatTitle
					requestedTrack:(NSDictionary *)requestedTrack
					   completion:(void (^)(NSArray *tracks, NSInteger index, TDError *error))completion;

@end
