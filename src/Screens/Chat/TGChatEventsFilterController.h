#import <UIKit/UIKit.h>

@interface TGChatEventsFilterController : UITableViewController

@property (nonatomic, copy) void (^completion)(NSArray *filters, NSArray *userIds);

- (instancetype)initWithFilters:(NSArray *)filters
				 administrators:(NSArray *)administrators
						userIds:(NSArray *)userIds;

@end
