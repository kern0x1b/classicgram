#import "TGChatEventsOtherViewController.h"
#import "TGChatEventsOtherListBridge.h"
#import "TGChatEventsOtherModels.h"
#import "TGChatEventsCategories.h"

@interface TGChatEventsOtherViewController () <TGChatEventsOtherListHandler>
@property (nonatomic, strong) NSMutableArray *selection;
@property (nonatomic, strong) NSArray *categories;
@property (nonatomic, strong) TGChatEventsOtherListBridge *list;
@end

@implementation TGChatEventsOtherViewController

- (instancetype)initWithSelection:(NSMutableArray *)selection {
	TGChatEventsOtherListBridge *list = [[TGChatEventsOtherListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_selection = selection;
		_categories = TGEventsOtherCategories();
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGChatEventsOtherModels *container, NSError *error))completion {
	TGChatEventsOtherModels *container = [[TGChatEventsOtherModels alloc] init];
	container.models = self.categories;
	completion(container, nil);
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	return TGEventsCategorySelected(self.selection, model);
}

- (void)selectModel:(NSDictionary *)model {
	BOOL selected = !TGEventsCategorySelected(self.selection, model);
	TGEventsSetCategorySelected(self.selection, model, selected);
	[self refreshScreen];
}

@end
