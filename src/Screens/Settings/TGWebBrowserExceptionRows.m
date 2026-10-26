#import "TGWebBrowserExceptionRows.h"
#import "TGTableRow.h"

NSString *TGWebBrowserExceptionRemovalURL(NSDictionary *entry) {
	NSString *url = entry[@"url"];
	if (!url.length)
		url = entry[@"domain"];
	return url;
}

NSArray *TGWebBrowserExceptionRows(NSArray *entries, NSString *identifierPrefix, void (^remove)(NSString *url)) {
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (NSDictionary *entry in entries) {
		NSString *identifier = [NSString stringWithFormat:@"%@.%ld", identifierPrefix, (long)index];
		NSString *url = TGWebBrowserExceptionRemovalURL(entry);
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier title:entry[@"domain"] detail:nil copyable:NO];
		row.removeAction = ^{
			remove(url);
		};
		[rows addObject:row];
		index++;
	}
	return rows;
}
