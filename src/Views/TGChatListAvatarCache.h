#import <UIKit/UIKit.h>

@class TDChat;

typedef NS_ENUM(NSInteger, TGChatListFirstAvatarLookup) {
	TGChatListFirstAvatarLookupNone,
	TGChatListFirstAvatarLookupPending,
	TGChatListFirstAvatarLookupReady,
};

NSString *TGAvatarKeyForChat(TDChat *chat);
NSString *TGAvatarKeyForPoster(NSDictionary *poster);

@interface TGChatListAvatarCache : NSObject

@property (nonatomic, strong, readonly) NSMutableDictionary *images;
@property (nonatomic, strong, readonly) NSMutableDictionary *minis;
@property (nonatomic, strong, readonly) NSMutableSet *requested;
@property (nonatomic, strong, readonly) NSMutableSet *inFlight;
@property (nonatomic, strong, readonly) NSMutableSet *failedOnce;
@property (nonatomic, assign) BOOL warmedFirstFrame;

+ (UIImage *)roundedAvatarImage:(UIImage *)source;
+ (UIImage *)roundedMiniAvatarImage:(UIImage *)source;
+ (CGFloat)displayScale;
+ (NSString *)diskKeyForAvatarKey:(NSString *)avatarKey;
+ (TGChatListFirstAvatarLookup)firstFrameImage:(UIImage **)image forAvatarKey:(NSString *)avatarKey;
+ (void)runWhenFirstFramePrefetched:(dispatch_block_t)block;

@end
