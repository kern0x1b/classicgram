#import "TGStoryViewer.h"

@implementation TGStoryViewer

- (instancetype)initWithActorId:(int64_t)actorId name:(NSString *)name emoji:(NSString *)emoji date:(int32_t)date {
	self = [super init];
	if (self) {
		_actorId = actorId;
		_name = name ?: @"";
		_emoji = emoji ?: @"";
		_date = date;
	}
	return self;
}

@end
