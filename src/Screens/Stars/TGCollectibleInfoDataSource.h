#import <Foundation/Foundation.h>
#import "TGCollectibleInfoScreen.h"

@class TGTableScreenController;

@interface TGCollectibleInfoDataSource : NSObject <TGCollectibleInfoScreenSource>

@property (nonatomic, weak) TGTableScreenController *controller;
@property (nonatomic, copy, readonly) NSString *screenTitle;
@property (nonatomic, copy, readonly) NSString *infoSentence;

- (instancetype)initWithCollectibleType:(NSDictionary *)type title:(NSString *)title;
- (void)load;

@end
