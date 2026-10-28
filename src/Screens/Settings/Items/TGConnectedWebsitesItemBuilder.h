#import <Foundation/Foundation.h>
#import "TGConnectedWebsitesItem.h"

@class TDConnectedWebsite;

@interface TGConnectedWebsitesItemBuilder : NSObject

+ (TGConnectedWebsitesItem *)itemFromSite:(TDConnectedWebsite *)site botName:(NSString *)botName;

@end
