#import "TDUser.h"
#import "TDError.h"
#import "TGCloseFriendsScreenBridge.h"
#import "TGCloseFriendsContent.h"
#import "TGCloseFriendsStatus.h"
#import "TGStrings.h"
#import "TGContactsService.h"
#import "TGClient+Contacts.h"

@interface TGCloseFriendsRow : NSObject <TGCloseFriendsItem>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long userId;
@property (nonatomic, assign) BOOL selected;

@end

@implementation TGCloseFriendsRow

@end

@implementation TGCloseFriendsScreenBridge {
	NSArray *_contacts;
	NSMutableSet *_chosen;
	BOOL _loaded;
	BOOL _loadFailed;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_contacts = @[];
		_chosen = [NSMutableSet set];
	}
	return self;
}

- (TGCloseFriendsContent *)content {
	NSMutableArray *items = [NSMutableArray array];
	if (_loaded && !_loadFailed) {
		for (TDUser *user in _contacts) {
			TGCloseFriendsRow *row = [[TGCloseFriendsRow alloc] init];
			row.title = [self nameOfUser:user];
			row.userId = user.identifier;
			row.selected = [_chosen containsObject:@(user.identifier)];
			[items addObject:row];
		}
	}
	TGCloseFriendsContent *content = [[TGCloseFriendsContent alloc] init];
	content.items = items;
	return content;
}

- (NSString *)nameOfUser:(TDUser *)user {
	NSString *first = user.firstName ?: @"";
	NSString *last = user.lastName ?: @"";
	NSString *name = [[NSString stringWithFormat:@"%@ %@", first, last]
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	return name.length ? name : TGStr_User_DeletedAccount();
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGContactsService contactsWithCompletion:^(NSArray *users, TDError *error) {
		TGCloseFriendsScreenBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil || ![users isKindOfClass:NSArray.class]) {
			strongSelf->_loaded = YES;
			strongSelf->_loadFailed = YES;
			completion([NSError errorWithDomain:@"TGCloseFriendsScreenBridge" code:0 userInfo:nil]);
			return;
		}
		strongSelf->_contacts = users;
		[TGContactsService contactCloseFriendsWithCompletion:^(NSArray *close, TDError *innerError) {
			TGCloseFriendsScreenBridge *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			innerSelf->_loaded = YES;
			if (innerError != nil || ![close isKindOfClass:NSArray.class]) {
				innerSelf->_loadFailed = YES;
				completion([NSError errorWithDomain:@"TGCloseFriendsScreenBridge" code:0 userInfo:nil]);
				return;
			}
			[innerSelf->_chosen removeAllObjects];
			for (TDUser *user in close) {
				[innerSelf->_chosen addObject:@(user.identifier)];
			}
			completion(nil);
		}];
	}];
}

- (void)selectItem:(id<TGCloseFriendsItem>)item {
	NSNumber *userId = @(item.userId);
	if ([_chosen containsObject:userId])
		[_chosen removeObject:userId];
	else
		[_chosen addObject:userId];
}

- (NSString *)captionText {
	return TGCloseFriendsFooterText(_loaded, _loadFailed, _chosen.count);
}

- (void)commit:(void (^)(NSError *error))completion {
	[[TGClient shared] setCloseFriends:[_chosen allObjects] completion:^(TDError *error) {
		completion(error == nil ? nil : [NSError errorWithDomain:@"TGCloseFriendsScreenBridge" code:0 userInfo:nil]);
	}];
}

@end
