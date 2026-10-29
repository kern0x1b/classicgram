#import "TGFlattenContacts.h"
#import "TDBirthdate.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"

static NSCalendar *TGFCGregorianCalendar(void) {
	static NSCalendar *calendar;
	if (!calendar)
		calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSGregorianCalendar];
	return calendar;
}

NSString *TGBirthdateText(TDBirthdate *birthdate) {
	NSInteger day = birthdate.day;
	NSInteger month = birthdate.month;
	if (day < 1 || month < 1 || month > 12)
		return nil;
	NSInteger year = birthdate.year;

	NSDateComponents *components = [[NSDateComponents alloc] init];
	components.day = day;
	components.month = month;
	components.year = year > 0 ? year : 2000;
	NSDate *date = [TGFCGregorianCalendar() dateFromComponents:components];

	int stamp = (int)[date timeIntervalSince1970];
	return year > 0 ? [TGDateUtils stringForFullDate:stamp]
					: [TGDateUtils stringForDayAndMonth:stamp];
}

BOOL TGBirthdateIsToday(TDBirthdate *birthdate) {
	NSInteger day = birthdate.day;
	NSInteger month = birthdate.month;
	if (day < 1 || month < 1)
		return NO;
	NSDateComponents *now = [TGFCGregorianCalendar()
		components:(NSDayCalendarUnit | NSMonthCalendarUnit)
		  fromDate:[NSDate date]];
	return now.day == day && now.month == month;
}
