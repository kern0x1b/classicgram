#import "TGPrivacyContactPickerRowCell.h"
#import "TGPrivacyContactPickerData.h"
#import "TGTheme.h"

@implementation TGPrivacyContactPickerData (TGTableSlot)

- (Class)slotCellClass {
	return [TGPrivacyContactPickerRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGPrivacyContactPickerData class]])
		return NO;
	TGPrivacyContactPickerData *other = (TGPrivacyContactPickerData *)data;
	return (self.title == other.title || [self.title isEqualToString:other.title]) && self.chosen == other.chosen;
}

@end

@implementation TGPrivacyContactPickerRowCell

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGPrivacyContactPickerData *contact = (TGPrivacyContactPickerData *)data;
	[[TGTheme shared] styleCell:self];
	self.textLabel.text = contact.title;
	self.textLabel.font = [UIFont boldSystemFontOfSize:17];
	self.textLabel.textColor = contact.chosen
		? [[TGTheme shared] groupedInfoColour]
		: [[TGTheme shared] groupedTitleColour];
	self.accessoryType = contact.chosen ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
}

@end
