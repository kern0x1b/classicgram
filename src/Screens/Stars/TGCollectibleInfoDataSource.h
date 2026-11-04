#import <Foundation/Foundation.h>
#import "TGCollectibleInfoScreen.h"

@class TDCollectibleItemType;
@class TGTableScreenController;

@interface TGCollectibleInfoDataSource : NSObject <TGCollectibleInfoScreenSource>

@property (nonatomic, weak) TGTableScreenController *controller;
@property (nonatomic, copy, readonly) NSString *screenTitle;

- (instancetype)initWithCollectibleType:(TDCollectibleItemType *)type title:(NSString *)title;
- (void)load;

@end
