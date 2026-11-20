#import "TGPrivacyRowModel.h"

@interface TGPrivacyRowModel ()

@property (nonatomic, copy, readwrite) NSString *identifier;
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite) NSString *detail;
@property (nonatomic, copy, readwrite) NSString *setting;
@property (nonatomic, assign, readwrite) NSInteger current;
@property (nonatomic, assign, readwrite) BOOL on;
@property (nonatomic, assign, readwrite) BOOL enabled;
@property (nonatomic, assign, readwrite) BOOL isRule;
@property (nonatomic, assign, readwrite) BOOL isNewChats;
@property (nonatomic, assign, readwrite) BOOL isReadDate;
@property (nonatomic, assign, readwrite) BOOL isCloseFriends;
@property (nonatomic, assign, readwrite) BOOL isHiddenStories;
@property (nonatomic, assign, readwrite) BOOL isSensitive;

@end

@implementation TGPrivacyRowModel

+ (instancetype)ruleWithSetting:(NSString *)setting title:(NSString *)title detail:(NSString *)detail {
	TGPrivacyRowModel *model = [[self alloc] init];
	model.identifier = [@"rule_" stringByAppendingString:setting];
	model.setting = setting;
	model.title = title;
	model.detail = detail;
	model.isRule = YES;
	return model;
}

+ (instancetype)newChatsWithCurrent:(NSInteger)current detail:(NSString *)detail enabled:(BOOL)enabled {
	TGPrivacyRowModel *model = [[self alloc] init];
	model.identifier = @"new_chats";
	model.current = current;
	model.detail = detail;
	model.enabled = enabled;
	model.isNewChats = YES;
	return model;
}

+ (instancetype)readDateWithOn:(BOOL)on enabled:(BOOL)enabled {
	TGPrivacyRowModel *model = [[self alloc] init];
	model.identifier = @"read_date";
	model.on = on;
	model.enabled = enabled;
	model.isReadDate = YES;
	return model;
}

+ (instancetype)closeFriends {
	TGPrivacyRowModel *model = [[self alloc] init];
	model.identifier = @"close_friends";
	model.detail = @"";
	model.isCloseFriends = YES;
	return model;
}

+ (instancetype)hiddenStories {
	TGPrivacyRowModel *model = [[self alloc] init];
	model.identifier = @"hidden_stories";
	model.detail = @"";
	model.isHiddenStories = YES;
	return model;
}

+ (instancetype)sensitiveWithOn:(BOOL)on enabled:(BOOL)enabled {
	TGPrivacyRowModel *model = [[self alloc] init];
	model.identifier = @"sensitive_content";
	model.on = on;
	model.enabled = enabled;
	model.isSensitive = YES;
	return model;
}

@end
