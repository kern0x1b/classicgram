#import "TGChatListLayoutScreenBridge.h"
#import "TGChatListLayoutContent.h"
#import "TGPreferenceFlags.h"

@interface TGChatListLayoutRow : NSObject <TGChatListLayoutItem>

@property (nonatomic, copy) NSString *layoutId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL selected;

@end

@implementation TGChatListLayoutRow

@end

@implementation TGChatListLayoutScreenBridge

- (TGChatListLayoutContent *)content {
	NSArray *layouts = [TGPreferenceFlags chatListLayouts];
	NSArray *titles = [TGPreferenceFlags chatListLayoutTitles];
	NSString *current = [TGPreferenceFlags chatListLayout];
	NSMutableArray *items = [NSMutableArray array];
	for (NSUInteger index = 0; index < layouts.count && index < titles.count; index++) {
		TGChatListLayoutRow *row = [[TGChatListLayoutRow alloc] init];
		row.layoutId = layouts[index];
		row.title = titles[index];
		row.selected = [row.layoutId isEqualToString:current];
		[items addObject:row];
	}
	TGChatListLayoutContent *content = [[TGChatListLayoutContent alloc] init];
	content.layouts = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (void)selectItem:(id<TGChatListLayoutItem>)item {
	[TGPreferenceFlags setChatListLayout:item.layoutId];
}

@end
