#import <Foundation/Foundation.h>

@interface TGSavedMessagesContent : NSObject

@property (nonatomic, copy) NSArray *messageHits;
@property (nonatomic, copy) NSArray *statusRows;
@property (nonatomic, copy) NSArray *topicHits;
@property (nonatomic, copy) NSArray *topics;

@end
