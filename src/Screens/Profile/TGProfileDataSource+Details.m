#import "TGProfileDataSourceInternal.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileDetailItem.h"
#import "TGProfileDetailItemBuilder.h"
#import "TGProfileDetailRowData.h"
#import "TGProfileDetailRowHeight.h"
#import "TDLib.h"

@implementation TGProfileDataSource (Details)

- (TGTableSection *)detailsSection {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"details" header:nil footer:nil];
	CGFloat width = [self detailContentWidth];
	for (NSArray *pair in self.controller.details) {
		TGTableRow *row = [self rowForDetailPair:pair
									  identifier:[NSString stringWithFormat:@"detail-%@", pair.firstObject]
										   width:width];
		if (row)
			[section addRow:row];
	}
	NSArray *gifts = self.controller.gifts;
	for (NSInteger index = 0; index < (NSInteger)gifts.count; index++) {
		NSArray *pair = @[ @"gift", [self.controller detailGiftValueAtIndex:index] ];
		[section addRow:[self rowForDetailPair:pair
									identifier:[NSString stringWithFormat:@"gift-%ld", (long)index]
										 width:width]];
	}
	return section;
}

- (TGTableRow *)rowForDetailPair:(NSArray *)pair identifier:(NSString *)identifier width:(CGFloat)width {
	TGProfileDetailItem *item = [TGProfileDetailItemBuilder itemFromPair:pair isSongPlaying:[self isSongPlaying]];
	if (!item)
		return nil;

	NSString *value = pair.count > 1 ? pair[1] : nil;
	TGProfileDetailRowData *data = [[TGProfileDetailRowData alloc] init];
	data.item = item;
	data.textToCopy = value.length ? value : nil;

	CGFloat height = TGProfileDetailRowHeightForValue(item.valueText, [UIFont boldSystemFontOfSize:15], width);
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier height:(NSInteger)ceil(height) data:data];
	if (item.selectable)
		row = [row tappedWith:[self tapActionForDetailPair:pair]];
	return row;
}

- (dispatch_block_t)tapActionForDetailPair:(NSArray *)pair {
	TGProfileViewController *controller = self.controller;
	__weak TGProfileViewController *weakController = controller;
	NSString *label = pair.firstObject;
	if ([label isEqualToString:@"note"])
		return ^{ [weakController editNote]; };
	if ([label isEqualToString:@"about"])
		return ^{ [weakController openBioEntityIfAny]; };
	if ([label isEqualToString:@"groups in common"])
		return ^{ [weakController openCommonGroups]; };
	if ([label isEqualToString:@"invite link"])
		return ^{ [weakController showInviteLinkActions]; };
	if ([label isEqualToString:@"username"]) {
		if (controller.usernameIsCollectible)
			return ^{ [weakController showCollectibleInfoForUsername:weakController.collectibleUsername]; };
		NSString *username = pair.count > 1 ? pair[1] : @"";
		return ^{ [weakController showUsernameCode:username]; };
	}
	if ([label isEqualToString:@"mobile"])
		return ^{ [weakController dialPhoneNumber]; };
	if ([label isEqualToString:@"song"])
		return ^{ [weakController toggleSongPlayback]; };
	return nil;
}

- (BOOL)isSongPlaying {
	TGProfileViewController *controller = self.controller;
	return controller.songPlayer.playing
		&& controller.songPlayerFileId == controller.profileAudioInfo.audio.identifier;
}

- (CGFloat)detailContentWidth {
	TGProfileViewController *controller = self.controller;
	CGFloat width = controller.tableView.bounds.size.width;
	CGFloat inset = controller.groupedInset > 0.5f ? controller.groupedInset : 10;
	return MAX(80, width - inset * 2);
}

@end
