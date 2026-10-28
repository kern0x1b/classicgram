#import <Foundation/Foundation.h>

@class TDFile;
@class TDPhoto;
@class TDRichText;
@class TDPageBlock;
@class TDThumbnail;
@class TDWebPageInstantView;

NS_ASSUME_NONNULL_BEGIN

NSString *_Nullable TGWebPageKindName(NSString *_Nullable typeName, NSString *prefix);
void TGWebPageSetString(NSMutableDictionary *out, NSString *key, NSString *_Nullable value);
NSNumber *_Nullable TGWebPageFileId(TDFile *_Nullable file);
void TGWebPageAddPhoto(NSMutableDictionary *out, TDPhoto *_Nullable photo);
void TGWebPageAddThumbnail(NSMutableDictionary *out, TDThumbnail *_Nullable thumbnail);

NSDictionary *_Nullable TGWebPageRichPair(TDRichText *_Nullable node, NSString *textKey, NSString *runsKey);
NSArray *TGWebPageBlocks(NSArray<TDPageBlock *> *_Nullable blocks);
NSDictionary *_Nullable TGWebPageInstantView(TDWebPageInstantView *_Nullable view);

NS_ASSUME_NONNULL_END
