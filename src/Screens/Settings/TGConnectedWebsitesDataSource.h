#import <Foundation/Foundation.h>
#import "TGConnectedWebsitesScreen.h"

@interface TGConnectedWebsitesDataSource : NSObject <TGConnectedWebsitesScreenSource>

@property (nonatomic, copy) NSArray *websites;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, copy) void (^onRemove)(NSDictionary *site);
@property (nonatomic, copy) void (^onDisconnectAll)(void (^completion)(BOOL success));

@end
