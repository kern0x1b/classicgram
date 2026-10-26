#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSDictionary *TGTrFormattedText(NSString * _Nullable text, NSArray * _Nullable entities);
NSDictionary * _Nullable TGTrPack(id _Nullable raw);
NSDictionary * _Nullable TGTrTranscript(id _Nullable raw);
id _Nullable TGTrStringValue(id _Nullable raw);

NS_ASSUME_NONNULL_END
