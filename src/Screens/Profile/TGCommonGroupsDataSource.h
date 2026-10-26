#import <Foundation/Foundation.h>
#import "TGCommonGroupsScreen.h"

@interface TGCommonGroupsDataSource : NSObject <TGCommonGroupsScreenSource>

@property (nonatomic, copy) NSArray *chats;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, copy) void (^onPick)(NSDictionary *chat);

@end
