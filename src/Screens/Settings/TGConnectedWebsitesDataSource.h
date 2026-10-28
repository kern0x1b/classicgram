#import <Foundation/Foundation.h>
#import "TGConnectedWebsitesScreen.h"

@class TDConnectedWebsite;

@interface TGConnectedWebsitesDataSource : NSObject <TGConnectedWebsitesScreenSource>

@property (nonatomic, copy) NSArray<TDConnectedWebsite *> *websites;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, copy) void (^onRemove)(TDConnectedWebsite *site);
@property (nonatomic, copy) NSString *(^botNameForUserId)(int64_t userId);
@property (nonatomic, copy) void (^onDisconnectAll)(void (^completion)(BOOL success));

@end
