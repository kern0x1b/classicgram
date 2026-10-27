#import "TGFolderEditorInternal.h"
#import "TGFolderEditorScreen.h"
#import "TGTableColourSwatchData.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

static const unsigned int kFolderTagColours[7] = {
	0xe15052, 0xe0802b, 0xa05ff3, 0x27a910, 0x27acce, 0x3391d4, 0xdd4371};

@interface TGFolderEditorViewController () <TGFolderEditorScreenSource>

@end

@implementation TGFolderEditorViewController

- (instancetype)initWithFolderId:(NSInteger)folderId {
	__block __weak TGFolderEditorViewController *source = nil;
	self = [super initWithBuilder:^{ return TGFolderEditorScreenBuild(source); } style:TGFolderEditorScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_folderId = folderId;
	_inviteLinks = [NSMutableArray array];
	return self;
}

#pragma mark - lifecycle

- (void)viewDidLoad {
	[super viewDidLoad];
	[self buildStatusLabel];
	[self loadDraft];
	[self loadChosenChatLimit];
	if (self.folderId)
		[self loadInviteLinks];
	else
		[self loadFolderLimit];
}

- (void)viewWillLayoutSubviews {
	[super viewWillLayoutSubviews];
	[self layoutStatusLabel];
}

#pragma mark - the screen

- (NSString *)screenTitle {
	return self.folderId ? TGStr_ChatListFolder_TitleEdit() : TGStr_ChatListFolder_TitleCreate();
}

- (BOOL)canSave {
	return self.draftLoaded && !self.savingDraft && [self trimmedTitle].length > 0;
}

- (void)saveDraft {
	[self commitDraft];
}

- (BOOL)showsFolderSections {
	return self.draftLoaded && self.folderId != 0;
}

- (NSArray *)detailRows {
	if (!self.draftLoaded)
		return @[];
	__weak typeof(self) weakSelf = self;
	NSString *title = self.draft[@"title"];
	TGTableRow *name = [TGTableRow textRowWithIdentifier:@"details.name"
												   title:nil
													text:[title isKindOfClass:[NSString class]] ? title : @""
											 placeholder:TGStr_ChatListFolder_NamePlaceholder()
												 numeric:NO
												  secure:NO
												 changed:^(NSString *text) {
													 [weakSelf nameChanged:text];
												 }];
	TGTableRow *icon = [TGTableRow disclosureRowWithIdentifier:@"details.icon"
														 title:TGStr_Folders_Icon()
														detail:[self iconDetail]
														action:^{
															[weakSelf pushIconPicker];
														}];
	NSMutableArray *colours = [NSMutableArray array];
	for (NSUInteger index = 0; index < 7; index++)
		[colours addObject:@(kFolderTagColours[index])];
	TGTableRow *colour = [TGTableRow componentRowWithIdentifier:@"details.colour"
														 height:44
														   data:[TGTableColourSwatchData dataWithSelectedColourId:[self draftColourId]
																										  colours:colours
																										   choose:^(NSInteger colourId) {
																											   [weakSelf selectColourId:colourId];
																										   }]];
	return @[ name, icon, colour ];
}

- (NSArray *)includeRows {
	if (!self.draftLoaded)
		return @[];
	return [self sectionRowsIncluding:YES];
}

- (NSArray *)excludeRows {
	if (!self.draftLoaded)
		return @[];
	return [self sectionRowsIncluding:NO];
}

- (NSArray *)inviteRows {
	if (!self.draftLoaded)
		return @[];
	return [self inviteLinkRows];
}

- (NSArray *)deleteRows {
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow destructiveRowWithIdentifier:@"delete"
												 title:TGStr_ChatList_AlertDeleteFolderTitle()
											   enabled:YES
												action:^{
													[weakSelf confirmDeleteFolder];
												}] ];
}

#pragma mark - status label

- (void)buildStatusLabel {
	self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.statusLabel.backgroundColor = [UIColor clearColor];
	self.statusLabel.textAlignment = NSTextAlignmentCenter;
	self.statusLabel.font = [UIFont systemFontOfSize:15];
	self.statusLabel.numberOfLines = 3;
	self.statusLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.statusLabel.userInteractionEnabled = NO;
	self.statusLabel.hidden = YES;
	[self.tableView addSubview:self.statusLabel];
}

- (void)layoutStatusLabel {
	if (!self.statusLabel || self.statusLabel.hidden)
		return;
	CGRect bounds = self.tableView.bounds;
	self.statusLabel.frame = CGRectMake(20,
		floor((bounds.size.height - 60) / 2), bounds.size.width - 40, 60);
	[self.tableView bringSubviewToFront:self.statusLabel];
}

- (void)showStatus:(NSString *)text {
	if (!text.length) {
		self.statusLabel.hidden = YES;
		return;
	}
	self.statusLabel.text = text;
	self.statusLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.statusLabel.hidden = NO;
	[self layoutStatusLabel];
}

@end
