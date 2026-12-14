#import <Foundation/Foundation.h>

#import "TGChatListId.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGChatListChoice : NSObject

@property (nonatomic, assign) TGChatListId listId;
@property (nonatomic, copy) NSString *title;

+ (instancetype)choiceWithListId:(TGChatListId)listId title:(NSString *)title;

@end

NS_ASSUME_NONNULL_END
