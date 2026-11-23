#import <Foundation/Foundation.h>

@interface TGSavedMessagesTagRow : NSObject

@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, copy) NSString *label;
@property (nonatomic, readonly, assign) int64_t customEmojiId;
@property (nonatomic, readonly, assign) NSInteger count;

+ (instancetype)rowWithKey:(NSString *)key label:(NSString *)label customEmojiId:(int64_t)customEmojiId count:(NSInteger)count;

@end
