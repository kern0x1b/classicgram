#import "TGChatEventsDataSource.h"
#import "TGActionSheet.h"

@interface TGChatEventsDataSource ()

@property (nonatomic, assign, readwrite) BOOL broadcastChannel;
@property (nonatomic, assign, readwrite) CGFloat rowWidth;
@property (nonatomic, strong) NSMutableArray *events;
@property (nonatomic, strong) NSArray *filters;
@property (nonatomic, strong) NSArray *userIds;
@property (nonatomic, strong) NSArray *administrators;
@property (nonatomic, strong) NSMutableSet *expandedGroupIds;
@property (nonatomic, copy) NSString *searchQuery;
@property (nonatomic, assign) long long oldestEventId;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) NSInteger loadGeneration;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;

- (void)redraw;

@end

@interface TGChatEventsDataSource (Grouping)

- (NSArray *)dayGroups;
- (NSString *)summaryForEvent:(NSDictionary *)event;
- (void)toggleGroupExpanded:(NSNumber *)groupKey;

@end

@interface TGChatEventsDataSource (Loading)

- (void)loadAdministrators;
- (void)loadChatKind;
- (void)reload;
- (void)loadNextPage;
- (void)handlePage:(NSArray *)events fromEventId:(long long)from;
- (void)searchQueryChanged:(NSString *)text;
- (void)runSearch;
- (void)runSearchNow;

@end

@interface TGChatEventsDataSource (Actions)

- (NSArray *)reportableEvents;
- (void)eventTapped:(NSDictionary *)event identifier:(NSString *)identifier;
- (void)spamBannerPressed;
- (void)presentFilter;
- (void)markReported:(NSArray *)messageIds;

@end
