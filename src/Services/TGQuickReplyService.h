#import <Foundation/Foundation.h>

@class TDError;

@interface TGQuickReplyService : NSObject

+ (void)addShortcutNamed:(NSString *)name markdownText:(NSString *)text completion:(void (^)(TDError *_Nullable error))completion;

+ (void)editShortcutMessageWithShortcutId:(NSInteger)shortcutId messageId:(int64_t)messageId markdownText:(NSString *)text completion:(void (^)(TDError *_Nullable error))completion;

+ (void)deleteShortcutMessagesWithShortcutId:(NSInteger)shortcutId messageIds:(NSArray<NSNumber *> *)messageIds completion:(void (^)(TDError *_Nullable error))completion;

+ (void)reorderShortcutsWithIds:(NSArray<NSNumber *> *)shortcutIds completion:(void (^)(TDError *_Nullable error))completion;

+ (void)deleteShortcutWithId:(NSInteger)shortcutId completion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGQuickReplyService+Facade.h"
