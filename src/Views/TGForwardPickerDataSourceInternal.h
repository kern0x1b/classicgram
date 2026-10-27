#import "TGForwardPickerDataSource.h"

@interface TGForwardPickerDataSource ()

@property (nonatomic, assign) NSInteger mode;
@property (nonatomic, strong) NSArray *chats;
@property (nonatomic, strong) NSArray *contacts;
@property (nonatomic, strong) NSArray *visibleRows;
@property (nonatomic, strong) NSArray *frequentChatIds;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, copy) NSString *chatsQuery;
@property (nonatomic, copy) NSString *contactsQuery;
@property (nonatomic, assign) BOOL contactsLoaded;
@property (nonatomic, assign) BOOL picking;
@property (nonatomic, strong) NSMutableDictionary *avatars;
@property (nonatomic, strong) NSMutableSet *avatarsRequested;
@property (nonatomic, strong) NSMutableArray *pickedChatIds;
@property (nonatomic, strong) NSMutableArray *pickedUserIds;

- (void)refreshRows;
- (void)redrawIfLoaded;
- (BOOL)isRowPicked:(NSDictionary *)row;
- (NSUInteger)pickedCount;
- (NSMutableArray *)pickedListForCurrentMode;
- (NSString *)titleForRow:(NSDictionary *)row;

@end

@interface TGForwardPickerDataSource (Picking)

- (void)pickRow:(NSDictionary *)row;
- (void)finishMultiplePicks;

@end
