#import "TGAvatarArrivalCoalescer.h"

@interface TGAvatarArrivalCoalescer ()
@property (nonatomic, copy) TGAvatarArrivalSchedule schedule;
@property (nonatomic, copy) TGAvatarArrivalFlush flush;
@property (nonatomic, strong) NSMutableSet *pendingKeys;
@property (nonatomic, assign) BOOL flushScheduled;
@property (nonatomic, assign) NSUInteger flushCount;
@end

@implementation TGAvatarArrivalCoalescer

- (instancetype)initWithSchedule:(TGAvatarArrivalSchedule)schedule
						   flush:(TGAvatarArrivalFlush)flush {
	self = [super init];
	if (self) {
		_schedule = [schedule copy];
		_flush = [flush copy];
		_pendingKeys = [NSMutableSet set];
	}
	return self;
}

- (void)noteArrivalForKey:(NSString *)avatarKey {
	if (!avatarKey.length)
		return;
	[self.pendingKeys addObject:avatarKey];
	if (self.flushScheduled)
		return;
	self.flushScheduled = YES;
	__weak typeof(self) weakSelf = self;
	self.schedule(^{
		TGAvatarArrivalCoalescer *strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf runFlush];
	});
}

- (void)runFlush {
	NSSet *keys = self.pendingKeys;
	self.pendingKeys = [NSMutableSet set];
	self.flushScheduled = NO;
	self.flushCount++;
	self.flush(keys);
}

@end
