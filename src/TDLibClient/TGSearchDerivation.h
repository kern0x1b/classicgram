#import <Foundation/Foundation.h>

@class TDMessageContent;

NS_ASSUME_NONNULL_BEGIN

NSString *TGSearchTextForContent(TDMessageContent *_Nullable content);
NSNumber *_Nullable TGSearchPhotoIdForContent(TDMessageContent *_Nullable content);

NS_ASSUME_NONNULL_END
