#import "TGSavedMessagesRoute.h"
#import "TDUpdate.h"

TGSavedMessagesUpdate TGSavedMessagesUpdateForTypeName(NSString *typeName) {
	TDUpdateKind kind = TDUpdateKindForTypeName(typeName);
	if (kind == TDUpdateKindUpdateSavedMessagesTopic)
		return TGSavedMessagesUpdateTopic;
	if (kind == TDUpdateKindUpdateSavedMessagesTopicCount)
		return TGSavedMessagesUpdateTopicCount;
	if (kind == TDUpdateKindUpdateSavedMessagesTags)
		return TGSavedMessagesUpdateTags;
	return TGSavedMessagesUpdateNone;
}
