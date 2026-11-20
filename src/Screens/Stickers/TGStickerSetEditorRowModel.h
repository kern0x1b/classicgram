#import <Foundation/Foundation.h>

@interface TGStickerSetEditorRowModel : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *emoji;
@property (nonatomic, assign) BOOL pending;
@property (nonatomic, copy) NSString *path;
@property (nonatomic, copy) NSString *uniqueId;
@property (nonatomic, assign) long long thumbFileId;
@property (nonatomic, assign) BOOL isSticker;
@property (nonatomic, assign) BOOL isAdd;

@end
