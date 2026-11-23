#import <Foundation/Foundation.h>

@interface TGPrivacyRowModel : NSObject

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *detail;
@property (nonatomic, copy, readonly) NSString *setting;
@property (nonatomic, assign, readonly) NSInteger current;
@property (nonatomic, assign, readonly) BOOL on;
@property (nonatomic, assign, readonly) BOOL enabled;
@property (nonatomic, assign, readonly) BOOL isRule;
@property (nonatomic, assign, readonly) BOOL isNewChats;
@property (nonatomic, assign, readonly) BOOL isReadDate;
@property (nonatomic, assign, readonly) BOOL isCloseFriends;
@property (nonatomic, assign, readonly) BOOL isHiddenStories;
@property (nonatomic, assign, readonly) BOOL isSensitive;

+ (instancetype)ruleWithSetting:(NSString *)setting title:(NSString *)title detail:(NSString *)detail;
+ (instancetype)newChatsWithCurrent:(NSInteger)current detail:(NSString *)detail enabled:(BOOL)enabled;
+ (instancetype)readDateWithOn:(BOOL)on enabled:(BOOL)enabled;
+ (instancetype)closeFriends;
+ (instancetype)hiddenStories;
+ (instancetype)sensitiveWithOn:(BOOL)on enabled:(BOOL)enabled;

@end
