#import <Foundation/Foundation.h>
#import "TGSearchBridge.h"

@class TGSearchRowModel;

@protocol TGSearchListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (BOOL)isSelectedRowsModel:(TGSearchRowModel *)model;
- (BOOL)isSelectedTagsModel:(TGSearchRowModel *)model;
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

@end

@interface TGSearchListItem : NSObject <TGSearchItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) BOOL clearable;
@property (nonatomic, assign) BOOL first;
@property (nonatomic, assign) BOOL generic;
@property (nonatomic, strong) id image;
@property (nonatomic, assign) BOOL isMessage;
@property (nonatomic, assign) BOOL removable;
@property (nonatomic, strong) id row;
@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGSearchListBridge : NSObject <TGSearchBridge>

@property (nonatomic, weak) id<TGSearchListHandler> handler;
@property (nonatomic, copy) NSArray *rowsModels;
@property (nonatomic, copy) NSArray *tagsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
