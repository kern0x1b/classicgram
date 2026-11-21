#import <Foundation/Foundation.h>
#import "TGEmojiKeywordsContent.h"

@protocol TGEmojiKeywordsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) long long rowId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGEmojiKeywordsBridge <NSObject>

- (TGEmojiKeywordsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)selectItem:(id<TGEmojiKeywordsItem>)item;

@end
