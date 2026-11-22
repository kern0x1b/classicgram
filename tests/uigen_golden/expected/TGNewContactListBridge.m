#import "TGNewContactListBridge.h"
#import "TGNewContactPhoneRow.h"

@implementation TGNewContactListItem

@end

@implementation TGNewContactListBridge

- (TGNewContactContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGNewContactPhoneRow *model in self.models) {
		TGNewContactListItem *item = [[TGNewContactListItem alloc] init];
		item.model = model;
		item.canRemove = model.canRemove;
		item.editable = model.editable;
		item.key = model.key;
		item.knownHidden = model.knownHidden;
		item.knownWithPhone = model.knownWithPhone;
		item.label = model.label;
		item.rowId = model.rowId;
		item.text = model.text;
		[items addObject:item];
	}
	TGNewContactContent *content = [[TGNewContactContent alloc] init];
	content.phones = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGNewContactListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGNewContactItem>)item {
	[self.handler selectModel:((TGNewContactListItem *)item).model];
}

- (void)changeItem:(id<TGNewContactItem>)item text:(NSString *)text {
	[self.handler changeModel:((TGNewContactListItem *)item).model text:text];
}

- (void)focusItem:(id<TGNewContactItem>)item {
	[self.handler focusModel:((TGNewContactListItem *)item).model];
}

- (void)removeItem:(id<TGNewContactItem>)item {
	[self.handler removeModel:((TGNewContactListItem *)item).model];
}

- (id)photo {
	return [self.handler photo];
}

- (NSString *)firstName {
	return [self.handler firstName];
}

- (NSString *)lastName {
	return [self.handler lastName];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)phoneStatus {
	return [self.handler phoneStatus];
}

- (BOOL)canSave {
	return [self.handler canSave];
}

- (BOOL)hasOptions {
	return [self.handler hasOptions];
}

- (BOOL)showsQRSection {
	return [self.handler showsQRSection];
}

- (BOOL)showsPhoto {
	return [self.handler showsPhoto];
}

- (BOOL)hidesPhoto {
	return [self.handler hidesPhoto];
}

- (BOOL)hasSync {
	return [self.handler hasSync];
}

- (BOOL)offersShareException {
	return [self.handler offersShareException];
}

- (BOOL)syncToPhone {
	return [self.handler syncToPhone];
}

- (BOOL)sharePhoneNumber {
	return [self.handler sharePhoneNumber];
}

- (void)cancelTapped {
	[self.handler cancelTapped];
}

- (void)doneTapped {
	[self.handler doneTapped];
}

- (void)photoPicked:(UIImage *)image {
	[self.handler photoPicked:image];
}

- (void)qrTapped {
	[self.handler qrTapped];
}

- (void)setFirstName:(NSString *)value {
	[self.handler setFirstName:value];
}

- (void)setLastName:(NSString *)value {
	[self.handler setLastName:value];
}

- (void)setSharePhoneNumber:(BOOL)value {
	[self.handler setSharePhoneNumber:value];
}

- (void)setSyncToPhone:(BOOL)value {
	[self.handler setSyncToPhone:value];
}

@end
