#import <Foundation/Foundation.h>
#import "TGEmojiKeywordsBridge.h"

@class TGEmojiKeywordsRow;

@protocol TGEmojiKeywordsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectCategoryRowsModel:(TGEmojiKeywordsRow *)model;
- (void)selectEmojiRowsModel:(TGEmojiKeywordsRow *)model;
- (void)selectExactRowsModel:(TGEmojiKeywordsRow *)model;
- (void)selectSuggestionRowsModel:(TGEmojiKeywordsRow *)model;
- (NSString *)screenTitle;
- (BOOL)searchVisible;
- (BOOL)showsCategories;
- (BOOL)showsEmojis;
- (BOOL)isSearching;
- (BOOL)isLoading;
- (BOOL)searchPending;
- (NSString *)categoriesFooter;
- (NSString *)emojisFooter;
- (NSString *)exactHeader;
- (NSString *)suggestionsHeader;
- (NSString *)suggestionsFooter;
- (void)searchChanged:(NSString *)value;

@end

@interface TGEmojiKeywordsListItem : NSObject <TGEmojiKeywordsItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGEmojiKeywordsListBridge : NSObject <TGEmojiKeywordsBridge>

@property (nonatomic, weak) id<TGEmojiKeywordsListHandler> handler;
@property (nonatomic, copy) NSArray *categoryRowsModels;
@property (nonatomic, copy) NSArray *emojiRowsModels;
@property (nonatomic, copy) NSArray *exactRowsModels;
@property (nonatomic, copy) NSArray *suggestionRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
