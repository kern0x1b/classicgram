#import "TGFlattenContacts.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGFlattenValues.h"
#import "TDLib.h"

static NSDictionary *TGFCDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

NSString *TGFirstUsername(TDUser *user) {
	NSString *active = user.usernames.activeUsernames.firstObject;
	return active ?: user.usernames.editableUsername ?: @"";
}

NSDictionary *TGFlatUser(TDUser *user) {
	if (!user)
		return nil;
	NSNumber *photo = user.profilePhoto.small ? @(user.profilePhoto.small.identifier) : nil;
	return @{
		@"id" : @(user.identifier),
		@"first_name" : user.firstName,
		@"last_name" : user.lastName,
		@"phone" : user.phoneNumber,
		@"username" : TGFirstUsername(user),
		@"photoFileId" : photo ?: (id)[NSNull null],
		@"isContact" : @(user.isContact),
		@"isMutualContact" : @(user.isMutualContact),
		@"isCloseFriend" : @(user.isCloseFriend),
		@"isPremium" : @(user.isPremium),
		@"restrictionReason" : user.restrictionInfo.restrictionReason ?: @"",
	};
}

static NSCalendar *TGFCGregorianCalendar(void) {
	static NSCalendar *calendar;
	if (!calendar)
		calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSGregorianCalendar];
	return calendar;
}

NSDictionary *TGBirthdateInfo(id value) {
	NSDictionary *b = TGFCDict(value);
	NSInteger day = TGFlattenInteger(TGFlattenDictOf(b)[@"day"]);
	NSInteger month = TGFlattenInteger(TGFlattenDictOf(b)[@"month"]);
	if (day < 1 || month < 1 || month > 12)
		return nil;
	NSInteger year = TGFlattenInteger(TGFlattenDictOf(b)[@"year"]);

	NSDateComponents *components = [[NSDateComponents alloc] init];
	components.day = day;
	components.month = month;
	components.year = year > 0 ? year : 2000;
	NSDate *date = [TGFCGregorianCalendar() dateFromComponents:components];

	int stamp = (int)[date timeIntervalSince1970];
	NSString *text = year > 0 ? [TGDateUtils stringForFullDate:stamp]
							  : [TGDateUtils stringForDayAndMonth:stamp];

	return @{@"day" : @(day),
		@"month" : @(month),
		@"year" : @(year),
		@"text" : text};
}

BOOL TGBirthdateIsToday(NSDictionary *birthdate) {
	NSDictionary *b = TGFCDict(birthdate);
	NSInteger day = TGFlattenInteger(TGFlattenDictOf(b)[@"day"]);
	NSInteger month = TGFlattenInteger(TGFlattenDictOf(b)[@"month"]);
	if (day < 1 || month < 1)
		return NO;
	NSDateComponents *now = [TGFCGregorianCalendar()
		components:(NSDayCalendarUnit | NSMonthCalendarUnit)
		  fromDate:[NSDate date]];
	return now.day == day && now.month == month;
}
