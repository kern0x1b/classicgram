#import <Foundation/Foundation.h>

@interface TGConnectedWebsitesItem : NSObject

@property (nonatomic, readonly) int64_t siteId;
@property (nonatomic, readonly, copy) NSString *titleText;
@property (nonatomic, readonly, copy) NSString *detailText;

- (instancetype)initWithSiteId:(int64_t)siteId
					 titleText:(NSString *)titleText
					detailText:(NSString *)detailText NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end
