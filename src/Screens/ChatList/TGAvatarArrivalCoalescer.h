#import <Foundation/Foundation.h>

typedef void (^TGAvatarArrivalSchedule)(dispatch_block_t block);
typedef void (^TGAvatarArrivalFlush)(NSSet *avatarKeys);

@interface TGAvatarArrivalCoalescer : NSObject

- (instancetype)initWithSchedule:(TGAvatarArrivalSchedule)schedule
						   flush:(TGAvatarArrivalFlush)flush;
- (void)noteArrivalForKey:(NSString *)avatarKey;

@property (nonatomic, readonly) NSUInteger flushCount;

@end
