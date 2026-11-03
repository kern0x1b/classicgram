#import <Foundation/Foundation.h>
#import "TGBotSearchBridge.h"

typedef NS_ENUM(NSInteger, TGBotSearchState) {
	TGBotSearchStateIdle = 0,
	TGBotSearchStateSearching,
	TGBotSearchStateNotFound,
	TGBotSearchStateLookupFailed,
	TGBotSearchStateNotBot,
	TGBotSearchStateNotEligible,
	TGBotSearchStateFound,
};

@interface TGBotSearchScreenBridge : NSObject <TGBotSearchBridge>

@property (nonatomic, assign) TGBotSearchState state;
@property (nonatomic, copy) NSString *resultUsername;
@property (nonatomic, copy) NSString *resultName;
@property (nonatomic, assign) int64_t resultUserId;
@property (nonatomic, copy) void (^onQueryChanged)(NSString *text);
@property (nonatomic, copy) void (^onPick)(int64_t userId, NSString *name);

@end
