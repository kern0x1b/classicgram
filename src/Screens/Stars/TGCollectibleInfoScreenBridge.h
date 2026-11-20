#import <Foundation/Foundation.h>
#import "TGCollectibleInfoBridge.h"

@class TDCollectibleItemType;
@class TGTableScreenController;

@interface TGCollectibleInfoScreenBridge : NSObject <TGCollectibleInfoBridge>

@property (nonatomic, weak) TGTableScreenController *controller;

- (instancetype)initWithCollectibleType:(TDCollectibleItemType *)type title:(NSString *)title;

@end
