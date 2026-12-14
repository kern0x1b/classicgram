#import "TGFolderListRow.h"

@implementation TGFolderListRow

- (instancetype)initWithKind:(TGFolderListRowKind)kind {
	self = [super init];
	if (self) {
		_kind = kind;
		_name = @"";
		_icon = @"";
	}
	return self;
}

+ (instancetype)allRow {
	return [[TGFolderListRow alloc] initWithKind:TGFolderListRowKindAll];
}

+ (instancetype)newFolderRow {
	return [[TGFolderListRow alloc] initWithKind:TGFolderListRowKindNew];
}

+ (instancetype)tagsRowWithValue:(BOOL)value {
	TGFolderListRow *row = [[TGFolderListRow alloc] initWithKind:TGFolderListRowKindTags];
	row->_value = value;
	return row;
}

+ (instancetype)folderRowWithIdentifier:(NSInteger)folderId name:(NSString *)name icon:(NSString *)icon {
	TGFolderListRow *row = [[TGFolderListRow alloc] initWithKind:TGFolderListRowKindFolder];
	row->_folderId = folderId;
	row->_name = name ?: @"";
	row->_icon = icon ?: @"";
	return row;
}

+ (instancetype)recommendedRowForEntry:(TDRecommendedChatFolder *)entry name:(NSString *)name icon:(NSString *)icon {
	TGFolderListRow *row = [[TGFolderListRow alloc] initWithKind:TGFolderListRowKindRecommended];
	row->_recommendation = entry;
	row->_name = name ?: @"";
	row->_icon = icon ?: @"";
	return row;
}

- (NSString *)key {
	switch (self.kind) {
		case TGFolderListRowKindAll:
			return @"all";
		case TGFolderListRowKindFolder:
			return [NSString stringWithFormat:@"folder.%ld", (long)self.folderId];
		case TGFolderListRowKindNew:
			return @"new";
		case TGFolderListRowKindTags:
			return @"tags";
		case TGFolderListRowKindRecommended:
			return [NSString stringWithFormat:@"recommended.%p", self.recommendation];
	}
	return @"";
}

- (BOOL)isAll {
	return self.kind == TGFolderListRowKindAll;
}

- (BOOL)isFolder {
	return self.kind == TGFolderListRowKindFolder;
}

- (BOOL)isNewFolder {
	return self.kind == TGFolderListRowKindNew;
}

- (BOOL)isTags {
	return self.kind == TGFolderListRowKindTags;
}

@end
