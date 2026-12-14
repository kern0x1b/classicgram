#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGGroupMemberRowKind) {
	TGGroupMemberRowKindMember = 0,
	TGGroupMemberRowKindRetry,
	TGGroupMemberRowKindEmpty,
};

typedef NS_ENUM(NSInteger, TGGroupMemberStatus) {
	TGGroupMemberStatusLeft = 0,
	TGGroupMemberStatusCreator,
	TGGroupMemberStatusAdministrator,
	TGGroupMemberStatusMember,
	TGGroupMemberStatusRestricted,
	TGGroupMemberStatusBanned,
};

@interface TGGroupMemberRow : NSObject

@property (nonatomic, assign) TGGroupMemberRowKind kind;
@property (nonatomic, assign) int64_t identifier;
@property (nonatomic, assign) BOOL isChat;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) TGGroupMemberStatus status;
@property (nonatomic, copy) NSString *customTitle;
@property (nonatomic, assign) NSInteger untilDate;
@property (nonatomic, assign) BOOL canBeEdited;
@property (nonatomic, copy) NSString *presenceText;
@property (nonatomic, assign) BOOL presenceIsOnline;
@property (nonatomic, copy) NSString *emptyTitle;
@property (nonatomic, copy) NSString *emptyHelp;
@property (nonatomic, readonly) BOOL isOwner;
@property (nonatomic, readonly) BOOL isAdmin;

+ (instancetype)retryRow;
+ (instancetype)emptyRowWithTitle:(NSString *)title help:(NSString *)help;

@end
