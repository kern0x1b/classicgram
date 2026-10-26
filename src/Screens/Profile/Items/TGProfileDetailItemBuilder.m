#import "TGProfileDetailItemBuilder.h"
#import "TGProfileDetailCellCatalogue.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGHexColour.h"

@implementation TGProfileDetailItemBuilder

+ (NSString *)displayLabelForKind:(NSString *)kind {
	if ([kind isEqualToString:@"mobile"])
		return TGStr_Profile_LabelMobile();
	if ([kind isEqualToString:@"about"])
		return TGStr_Profile_LabelBio();
	if ([kind isEqualToString:@"username"])
		return TGStr_Profile_LabelUsername();
	if ([kind isEqualToString:@"groups in common"])
		return TGStr_Profile_LabelGroups();
	if ([kind isEqualToString:@"invite link"])
		return TGStr_Profile_LabelLink();
	if ([kind isEqualToString:@"song"])
		return TGStr_Profile_SongLabel();
	if ([kind isEqualToString:@"note"])
		return TGStr_Profile_LabelNotes();
	if ([kind isEqualToString:@"members"])
		return TGStr_Profile_LabelMembers();
	if ([kind isEqualToString:@"admins"])
		return TGStr_Profile_LabelAdmins();
	if ([kind isEqualToString:@"subscription"])
		return TGStr_Profile_SubscriptionLabel();
	if ([kind isEqualToString:@"birthday"])
		return TGStr_Profile_LabelBirthday();
	if ([kind isEqualToString:@"status"])
		return TGStr_Profile_LabelStatus();
	if ([kind isEqualToString:@"restricted"])
		return TGStr_Profile_RestrictedLabel();
	if ([kind isEqualToString:@"contact"])
		return TGStr_Profile_ContactLabel();
	if ([kind isEqualToString:@"gift"])
		return TGStr_Profile_LabelGift();
	return kind;
}

+ (TGProfileDetailItem *)itemFromPair:(NSArray *)pair isSongPlaying:(BOOL)isSongPlaying {
	if (pair.count < 2)
		return nil;

	NSString *label = pair[0];
	NSString *value = pair[1];

	BOOL opens = [label isEqualToString:@"note"] || [label isEqualToString:@"groups in common"] || [label isEqualToString:@"invite link"] || [label isEqualToString:@"username"];
	BOOL isPhone = [label isEqualToString:@"mobile"];
	BOOL hiddenPhone = isPhone && pair.count > 2 && [pair[2] boolValue];
	BOOL isSong = [label isEqualToString:@"song"];
	BOOL isSelectable = opens || isSong || (isPhone && !hiddenPhone);

	if (isSong)
		value = [NSString stringWithFormat:@"%@  %@", (isSongPlaying ? @"⏸" : @"▶"), value ?: @""];

	UIColor *valueTextColor = hiddenPhone ? TGColourFromHex(0xaaaaaa)
										  : (isPhone ? TGColourFromHex(0x347fd4) : [UIColor blackColor]);

	return [[TGProfileDetailItem alloc] initWithKind:TGProfileDetailRowKindPlain
									 reuseIdentifier:[TGProfileDetailCellCatalogue reuseIdentifierForKind:TGProfileDetailRowKindPlain]
										   cellClass:[TGProfileDetailCellCatalogue cellClassForKind:TGProfileDetailRowKindPlain]
										   labelText:[self displayLabelForKind:label]
										   valueText:value
									  valueTextColor:valueTextColor
									 showsDisclosure:opens
										isSelectable:isSelectable
								  interactionEnabled:!hiddenPhone];
}

@end
