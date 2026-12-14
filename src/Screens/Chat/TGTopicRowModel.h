#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@class TDForumTopic;

@interface TGTopicRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, strong) TDForumTopic *topic;
@property (nonatomic, readonly, strong) UIImage *avatar;
@property (nonatomic, readonly, assign) BOOL canDelete;

+ (NSString *)identifierForTopic:(TDForumTopic *)topic;
+ (instancetype)modelWithTopic:(TDForumTopic *)topic avatar:(UIImage *)avatar canDelete:(BOOL)canDelete;

@end
