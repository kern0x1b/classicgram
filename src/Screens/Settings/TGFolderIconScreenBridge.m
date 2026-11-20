#import "TGFolderIconScreenBridge.h"
#import "TGFolderIconContent.h"
#import "TGFolderSupport.h"
#import "TGClient+ChatList.h"
#import "TGStrings.h"
#import "TGFolderService.h"

@interface TGFolderIconRow : NSObject <TGFolderIconItem>

@property (nonatomic, copy) NSString *iconId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL selected;

@end

@implementation TGFolderIconRow

@end

@implementation TGFolderIconScreenBridge {
	NSString *_currentIcon;
	NSArray *_iconNames;
}

- (instancetype)initWithCurrentIcon:(NSString *)currentIcon {
	self = [super init];
	if (self) {
		_currentIcon = [currentIcon copy];
		_iconNames = [TGFolderService folderIconNames];
	}
	return self;
}

- (TGFolderIconContent *)content {
	NSMutableArray *items = [NSMutableArray array];
	TGFolderIconRow *defaultRow = [[TGFolderIconRow alloc] init];
	defaultRow.iconId = @"";
	defaultRow.title = TGStr_UserInfo_NotificationsDefault();
	defaultRow.selected = _currentIcon.length == 0;
	[items addObject:defaultRow];
	for (NSString *name in _iconNames) {
		NSString *glyph = [TGFolderSupport glyphForIconName:name];
		TGFolderIconRow *row = [[TGFolderIconRow alloc] init];
		row.iconId = name;
		row.title = glyph ? [NSString stringWithFormat:@"%@  %@", glyph, name] : name;
		row.selected = [name isEqualToString:_currentIcon];
		[items addObject:row];
	}
	TGFolderIconContent *content = [[TGFolderIconContent alloc] init];
	content.icons = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

@end
