#ifndef TG_UPDATE_REPLAY_ACCESSORS_H
#define TG_UPDATE_REPLAY_ACCESSORS_H

#import <Foundation/Foundation.h>

@class TGClient;

typedef NS_ENUM(NSInteger, TGReplayScope) {
	TGReplayScopeGlobal,
	TGReplayScopeChat,
	TGReplayScopeStoredChat,
	TGReplayScopeUser
};

typedef id _Nullable (^TGReplayRead)(TGClient *client, int64_t identifier);

@interface TGReplayAccessor : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) TGReplayScope scope;
@property (nonatomic, copy) TGReplayRead read;
@end

NSArray<TGReplayAccessor *> *TGReplayAccessors(void);

#endif
