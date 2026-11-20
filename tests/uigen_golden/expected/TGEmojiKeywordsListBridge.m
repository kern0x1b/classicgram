#import "TGEmojiKeywordsListBridge.h"
#import "TGEmojiKeywordsRow.h"

@implementation TGEmojiKeywordsListItem

@end

@implementation TGEmojiKeywordsListBridge

- (TGEmojiKeywordsContent *)content {
	TGEmojiKeywordsContent *content = [[TGEmojiKeywordsContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.categoryRowsModels.count];
		NSUInteger position = 0;
		for (TGEmojiKeywordsRow *model in self.categoryRowsModels) {
			TGEmojiKeywordsListItem *item = [[TGEmojiKeywordsListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = model.detail;
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.categoryRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.emojiRowsModels.count];
		NSUInteger position = 0;
		for (TGEmojiKeywordsRow *model in self.emojiRowsModels) {
			TGEmojiKeywordsListItem *item = [[TGEmojiKeywordsListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = model.detail;
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.emojiRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.exactRowsModels.count];
		NSUInteger position = 0;
		for (TGEmojiKeywordsRow *model in self.exactRowsModels) {
			TGEmojiKeywordsListItem *item = [[TGEmojiKeywordsListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = model.detail;
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.exactRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.suggestionRowsModels.count];
		NSUInteger position = 0;
		for (TGEmojiKeywordsRow *model in self.suggestionRowsModels) {
			TGEmojiKeywordsListItem *item = [[TGEmojiKeywordsListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.detail = model.detail;
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.suggestionRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGEmojiKeywordsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.categoryRowsModels = error ? nil : modelsByList[@"categoryRows"];
		strongSelf.emojiRowsModels = error ? nil : modelsByList[@"emojiRows"];
		strongSelf.exactRowsModels = error ? nil : modelsByList[@"exactRows"];
		strongSelf.suggestionRowsModels = error ? nil : modelsByList[@"suggestionRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGEmojiKeywordsItem>)item {
	TGEmojiKeywordsListItem *listItem = (TGEmojiKeywordsListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectCategoryRowsModel:(TGEmojiKeywordsRow *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectEmojiRowsModel:(TGEmojiKeywordsRow *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectExactRowsModel:(TGEmojiKeywordsRow *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectSuggestionRowsModel:(TGEmojiKeywordsRow *)listItem.model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)searchVisible {
	return [self.handler searchVisible];
}

- (BOOL)showsCategories {
	return [self.handler showsCategories];
}

- (BOOL)showsEmojis {
	return [self.handler showsEmojis];
}

- (BOOL)isSearching {
	return [self.handler isSearching];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)searchPending {
	return [self.handler searchPending];
}

- (NSString *)categoriesFooter {
	return [self.handler categoriesFooter];
}

- (NSString *)emojisFooter {
	return [self.handler emojisFooter];
}

- (NSString *)exactHeader {
	return [self.handler exactHeader];
}

- (NSString *)suggestionsHeader {
	return [self.handler suggestionsHeader];
}

- (NSString *)suggestionsFooter {
	return [self.handler suggestionsFooter];
}

- (void)searchChanged:(NSString *)value {
	[self.handler searchChanged:value];
}

@end
