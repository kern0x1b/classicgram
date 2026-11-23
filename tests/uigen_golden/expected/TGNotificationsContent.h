#import <Foundation/Foundation.h>

@interface TGNotificationsContent : NSObject

@property (nonatomic, copy) NSArray *badgeRows;
@property (nonatomic, copy) NSArray *channelRows;
@property (nonatomic, copy) NSArray *contactRows;
@property (nonatomic, copy) NSArray *groupRows;
@property (nonatomic, copy) NSArray *inAppRows;
@property (nonatomic, copy) NSArray *privateRows;
@property (nonatomic, copy) NSArray *reactionRows;
@property (nonatomic, copy) NSArray *soundRows;
@property (nonatomic, copy) NSArray *storiesRows;

@end
