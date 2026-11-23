#import "TGContactActionData.h"
#import "TGFlatActionCell.h"
#import "TGStrings.h"

@implementation TGContactActionData

+ (instancetype)dataWithTitle:(NSString *)title iconName:(NSString *)iconName iconOrigin:(CGPoint)iconOrigin {
	TGContactActionData *data = [[TGContactActionData alloc] init];
	data.title = title;
	data.iconName = iconName;
	data.iconOrigin = iconOrigin;
	return data;
}

+ (instancetype)inviteData {
	return [self dataWithTitle:TGStr_Contacts_InviteFriends() iconName:@"ListIconInvite" iconOrigin:CGPointMake(13, 12)];
}

+ (instancetype)newGroupData {
	return [self dataWithTitle:TGStr_Compose_NewGroup() iconName:@"ListIconFriends" iconOrigin:CGPointMake(10, 12)];
}

+ (instancetype)newChannelData {
	return [self dataWithTitle:TGStr_Compose_NewChannel() iconName:@"ListIconFriends" iconOrigin:CGPointMake(10, 12)];
}

+ (instancetype)linkData {
	return [self dataWithTitle:TGStr_Contacts_QrCode_MyCode() iconName:@"ListIconInvite" iconOrigin:CGPointMake(13, 12)];
}

- (Class)slotCellClass {
	return TGFlatActionCell.class;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:TGContactActionData.class])
		return NO;
	TGContactActionData *other = (TGContactActionData *)slotData;
	return [self.title isEqual:other.title]
		&& [self.iconName isEqual:other.iconName]
		&& CGPointEqualToPoint(self.iconOrigin, other.iconOrigin);
}

@end
