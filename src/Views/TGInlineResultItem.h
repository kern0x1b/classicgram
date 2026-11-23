#import <Foundation/Foundation.h>
#import "TDLib.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGInlineResultItem : NSObject

@property (nonatomic, readonly, copy, nullable) NSString *identifier;
@property (nonatomic, readonly, copy, nullable) NSString *title;
@property (nonatomic, readonly, copy, nullable) NSString *detail;
@property (nonatomic, readonly) TDInlineQueryResultKind kind;
@property (nonatomic, readonly, strong, nullable) NSNumber *thumbnailFileId;
@property (nonatomic, readonly, strong, nullable) NSNumber *fileId;

+ (NSArray<TGInlineResultItem *> *)itemsForResults:(nullable NSArray<TDInlineQueryResult *> *)results;

@end

NS_ASSUME_NONNULL_END
