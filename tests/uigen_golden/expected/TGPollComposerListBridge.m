#import "TGPollComposerListBridge.h"
#import "TGPollOptionRow.h"

@implementation TGPollComposerListItem

@end

@implementation TGPollComposerListBridge

- (TGPollComposerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TGPollOptionRow *model in self.models) {
		TGPollComposerListItem *item = [[TGPollComposerListItem alloc] init];
		item.model = model;
		item.canRemove = model.canRemove;
		item.checked = model.checked;
		item.placeholder = model.placeholder;
		item.plain = model.plain;
		item.position = (NSInteger)position;
		item.showsCheck = model.showsCheck;
		item.text = model.text;
		[items addObject:item];
		position++;
	}
	TGPollComposerContent *content = [[TGPollComposerContent alloc] init];
	content.options = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGPollComposerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)changeItem:(id<TGPollComposerItem>)item text:(NSString *)text {
	[self.handler changeModel:((TGPollComposerListItem *)item).model text:text];
}

- (void)markItem:(id<TGPollComposerItem>)item {
	[self.handler markModel:((TGPollComposerListItem *)item).model];
}

- (void)removeItem:(id<TGPollComposerItem>)item {
	[self.handler removeModel:((TGPollComposerListItem *)item).model];
}

- (NSString *)questionText {
	return [self.handler questionText];
}

- (NSString *)explanationText {
	return [self.handler explanationText];
}

- (BOOL)anonymous {
	return [self.handler anonymous];
}

- (BOOL)multipleAnswers {
	return [self.handler multipleAnswers];
}

- (BOOL)quizMode {
	return [self.handler quizMode];
}

- (BOOL)allowsMultiple {
	return [self.handler allowsMultiple];
}

- (BOOL)canSend {
	return [self.handler canSend];
}

- (NSString *)optionsFooter {
	return [self.handler optionsFooter];
}

- (NSString *)settingsFooter {
	return [self.handler settingsFooter];
}

- (void)cancelPressed {
	[self.handler cancelPressed];
}

- (void)sendPressed {
	[self.handler sendPressed];
}

- (void)setAnonymous:(BOOL)value {
	[self.handler setAnonymous:value];
}

- (void)setExplanationText:(NSString *)value {
	[self.handler setExplanationText:value];
}

- (void)setMultipleAnswers:(BOOL)value {
	[self.handler setMultipleAnswers:value];
}

- (void)setQuestionText:(NSString *)value {
	[self.handler setQuestionText:value];
}

- (void)setQuizMode:(BOOL)value {
	[self.handler setQuizMode:value];
}

@end
