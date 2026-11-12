#import "TGGroupInfo.h"

@implementation TGGroupInfo

- (instancetype)initWithChat:(TDChat *)chat
				  supergroup:(TDSupergroup *)supergroup
		  supergroupFullInfo:(TDSupergroupFullInfo *)supergroupFullInfo
		  basicGroupFullInfo:(TDBasicGroupFullInfo *)basicGroupFullInfo {
	self = [super init];
	if (self != nil) {
		_chat = chat;
		_supergroup = supergroup;
		_supergroupFullInfo = supergroupFullInfo;
		_basicGroupFullInfo = basicGroupFullInfo;
	}
	return self;
}

@end
