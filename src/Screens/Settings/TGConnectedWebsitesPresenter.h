#import <Foundation/Foundation.h>

@class TGConnectedWebsitesItem;

@interface TGConnectedWebsitesPresenter : NSObject

- (TGConnectedWebsitesItem *)itemAtRow:(NSInteger)row;
- (void)updateWithSites:(NSArray *)sites;

@end
