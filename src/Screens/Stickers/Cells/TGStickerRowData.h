#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGStickerRowData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *emoji;
@property (nonatomic, assign) BOOL pending;
@property (nonatomic, copy) NSString *path;
@property (nonatomic, copy) NSString *uniqueId;
@property (nonatomic, assign) long long thumbFileId;

+ (instancetype)dataWithEmoji:(NSString *)emoji pending:(BOOL)pending path:(NSString *)path uniqueId:(NSString *)uniqueId thumbFileId:(long long)thumbFileId;

@end
