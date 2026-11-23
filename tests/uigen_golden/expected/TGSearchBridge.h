#import <Foundation/Foundation.h>
#import "TGSearchContent.h"

@protocol TGSearchItem <NSObject>

@property (nonatomic, readonly, assign) BOOL clearable;
@property (nonatomic, readonly, assign) BOOL first;
@property (nonatomic, readonly, assign) BOOL generic;
@property (nonatomic, readonly, strong) id image;
@property (nonatomic, readonly, assign) BOOL isMessage;
@property (nonatomic, readonly, assign) BOOL removable;
@property (nonatomic, readonly, strong) id row;
@property (nonatomic, readonly, copy) NSString *rowId;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGSearchBridge <NSObject>

- (TGSearchContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)searchPlaceholder;
- (NSString *)searchStatusText;
- (NSArray *)scopeSegments;
- (NSInteger)scopeIndex;
- (BOOL)hasMore;
- (BOOL)filterVisible;
- (NSInteger)filterHeight;
- (BOOL)chatTypesVisible;
- (NSArray *)chatTitles;
- (NSInteger)chatTypeIndex;
- (NSString *)scopeTitle;
- (NSString *)senderTitle;
- (BOOL)isScoped;
- (BOOL)showSender;
- (BOOL)senderSelected;
- (BOOL)hasTags;
- (NSString *)sheetTitle;
- (void)senderOptionsWithCompletion:(void (^)(NSArray *titles))completion;
- (void)applySender:(NSInteger)value;
- (void)cancel;
- (void)leaveScope;
- (void)loadMore;
- (void)searchTextChanged:(NSString *)value;
- (void)selectChatType:(NSInteger)value;
- (void)selectScope:(NSInteger)value;
- (void)selectTag:(NSInteger)value;
- (void)senderTapped;
- (void)selectItem:(id<TGSearchItem>)item;
- (void)longPressItem:(id<TGSearchItem>)item;
- (void)removeItem:(id<TGSearchItem>)item;

@end
