#import "TGForwardPickerRow.h"

@implementation TGForwardPickerRow

+ (instancetype)emptyRowWithData:(id)data height:(NSInteger)height {
	TGForwardPickerRow *row = [[self alloc] init];
	row.identifier = @"empty";
	row.sectionKey = @"";
	row.isEmpty = YES;
	row.rowData = data;
	row.height = height;
	return row;
}

+ (instancetype)chatRowWithIdentifier:(NSString *)identifier
						   sectionKey:(NSString *)sectionKey
						 sectionTitle:(NSString *)sectionTitle
						 sectionFirst:(BOOL)sectionFirst
							  rowData:(id)data
							   height:(NSInteger)height
							   source:(id)source {
	TGForwardPickerRow *row = [[self alloc] init];
	row.identifier = identifier;
	row.sectionKey = sectionKey;
	row.sectionTitle = sectionTitle;
	row.sectionFirst = sectionFirst;
	row.isChat = YES;
	row.rowData = data;
	row.height = height;
	row.source = source;
	return row;
}

@end
