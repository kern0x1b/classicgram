#import "TGSupergroupUsernameFields.h"
#import "TGStrings.h"

NSString *TGSupergroupUsernameHandle(id username) {
	return [username isKindOfClass:[NSString class]] ? [NSString stringWithFormat:@"@%@", username] : @"";
}

NSString *TGSupergroupUsernameDetail(id editable) {
	return [editable boolValue] ? TGStr_GroupInfo_PublicLink() : nil;
}
