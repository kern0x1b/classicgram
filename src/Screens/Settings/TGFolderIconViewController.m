#import "TGFolderIconViewController.h"
#import "TGFolderIconScreen.h"
#import "TGFolderSupport.h"
#import "TGClient+ChatList.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"

@interface TGFolderIconViewController () <TGFolderIconScreenSource>

@property (nonatomic, copy) NSString *currentIcon;
@property (nonatomic, copy) void (^iconCompletion)(NSString *iconName);
@property (nonatomic, strong) NSArray *iconNames;

@end

@implementation TGFolderIconViewController

- (instancetype)initWithCurrentIcon:(NSString *)currentIcon
						 completion:(void (^)(NSString *iconName))completion {
	__block __weak TGFolderIconViewController *source = nil;
	self = [super initWithBuilder:^{ return TGFolderIconScreenBuild(source); } style:TGFolderIconScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_currentIcon = [currentIcon copy] ?: @"";
	_iconCompletion = [completion copy];
	_iconNames = [[TGClient shared] folderIconNames] ?: @[];
	return self;
}

#pragma mark - the screen

- (NSArray *)iconRows {
	__weak typeof(self) weakSelf = self;
	NSString *current = self.currentIcon ?: @"";
	NSMutableArray *rows = [NSMutableArray array];

	TGTableRow *defaultRow = [TGTableRow valueRowWithIdentifier:@"icon.default"
														  title:TGStr_UserInfo_NotificationsDefault()
														 detail:nil
													   copyable:NO];
	defaultRow.checked = current.length == 0;
	defaultRow.action = ^{
		[weakSelf chooseIcon:@""];
	};
	[rows addObject:defaultRow];

	for (NSString *name in self.iconNames) {
		NSString *glyph = [TGFolderSupport glyphForIconName:name];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"icon.%@", name]
													   title:(glyph ? [NSString stringWithFormat:@"%@  %@", glyph, name] : name)
													  detail:nil
													copyable:NO];
		row.checked = [name isEqualToString:current];
		row.action = ^{
			[weakSelf chooseIcon:name];
		};
		[rows addObject:row];
	}
	return rows;
}

- (void)chooseIcon:(NSString *)name {
	self.currentIcon = name;
	if (self.iconCompletion)
		self.iconCompletion(name);
	[self.navigationController popViewControllerAnimated:YES];
}

@end
