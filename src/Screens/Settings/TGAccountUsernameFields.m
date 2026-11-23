#import "TGAccountUsernameFields.h"
#import "TGSectionHeaderTitle.h"
#import "TGStrings.h"

NSString *TGUsernameName(id username) {
	return [username isKindOfClass:[NSString class]] ? username : @"";
}

NSString *TGUsernameHandle(id username) {
	return [NSString stringWithFormat:@"@%@", TGUsernameName(username)];
}

NSString *TGUsernameActiveHeader(NSUInteger count) {
	return TGSectionHeaderTitle(TGStr_Username_SectionActive(), (NSInteger)count);
}

NSString *TGUsernameDisabledHeader(NSUInteger count) {
	return TGSectionHeaderTitle(TGStr_Username_SectionDisabled(), (NSInteger)count);
}
