#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGSavedMessagesUpdate) {
	TGSavedMessagesUpdateNone = 0,
	TGSavedMessagesUpdateTopic,
	TGSavedMessagesUpdateTopicCount,
	TGSavedMessagesUpdateTags,
};

TGSavedMessagesUpdate TGSavedMessagesUpdateForTypeName(NSString *typeName);
