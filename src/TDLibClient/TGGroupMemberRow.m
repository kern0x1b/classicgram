#import "TGGroupMemberRow.h"

@implementation TGGroupMemberRow

- (BOOL)isOwner {
	return self.status == TGGroupMemberStatusCreator;
}

- (BOOL)isAdmin {
	return self.status == TGGroupMemberStatusCreator || self.status == TGGroupMemberStatusAdministrator;
}

+ (instancetype)retryRow {
	TGGroupMemberRow *row = [[TGGroupMemberRow alloc] init];
	row.kind = TGGroupMemberRowKindRetry;
	return row;
}

+ (instancetype)emptyRowWithTitle:(NSString *)title help:(NSString *)help {
	TGGroupMemberRow *row = [[TGGroupMemberRow alloc] init];
	row.kind = TGGroupMemberRowKindEmpty;
	row.emptyTitle = title;
	row.emptyHelp = help;
	return row;
}

@end
