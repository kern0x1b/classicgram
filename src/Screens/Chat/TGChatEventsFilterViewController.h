#import "TGChatEventsFilterController.h"

@interface TGChatEventsFilterViewController : TGChatEventsFilterController

@property (nonatomic, copy) void (^completion)(NSArray *filters, NSArray *userIds);

- (instancetype)initWithFilters:(NSArray *)filters
				 administrators:(NSArray *)administrators
						userIds:(NSArray *)userIds;

@end
