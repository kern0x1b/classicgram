#import <Foundation/Foundation.h>
#import "TGTopicInfoScreen.h"

@interface TGTopicInfoDataSource : NSObject <TGTopicInfoScreenSource>

@property (nonatomic, strong) NSDictionary *topic;
@property (nonatomic, copy) NSString *topicName;
@property (nonatomic, assign) BOOL canPinMessages;
@property (nonatomic, strong) NSArray *recent;
@property (nonatomic, copy) dispatch_block_t onUnpinAll;

@end
