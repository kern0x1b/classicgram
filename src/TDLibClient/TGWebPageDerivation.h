#import <Foundation/Foundation.h>

@class TDFile;
@class TDPhoto;
@class TDThumbnail;

NS_ASSUME_NONNULL_BEGIN

NSString *_Nullable TGWebPageKindName(NSString *_Nullable typeName, NSString *prefix);
void TGWebPageSetString(NSMutableDictionary *out, NSString *key, NSString *_Nullable value);
NSNumber *_Nullable TGWebPageFileId(TDFile *_Nullable file);
void TGWebPageAddPhoto(NSMutableDictionary *out, TDPhoto *_Nullable photo);
void TGWebPageAddThumbnail(NSMutableDictionary *out, TDThumbnail *_Nullable thumbnail);

NS_ASSUME_NONNULL_END
