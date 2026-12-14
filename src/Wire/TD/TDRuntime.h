#import <Foundation/Foundation.h>
#import "TDObject.h"

typedef NS_ENUM(NSInteger, TDValueKind) {
	TDValueKindInt32 = 0,
	TDValueKindInt53,
	TDValueKindInt64,
	TDValueKindDouble,
	TDValueKindBool,
	TDValueKindString,
	TDValueKindBytes,
	TDValueKindObject
};

#ifdef __cplusplus
extern "C" {
#endif

int32_t TDReadInt32(NSDictionary * _Nonnull json, NSString * _Nonnull key);
int64_t TDReadInt64(NSDictionary * _Nonnull json, NSString * _Nonnull key);
double TDReadDouble(NSDictionary * _Nonnull json, NSString * _Nonnull key);
BOOL TDReadBool(NSDictionary * _Nonnull json, NSString * _Nonnull key);
NSString * _Nonnull TDReadString(NSDictionary * _Nonnull json, NSString * _Nonnull key);
NSData * _Nonnull TDReadBytes(NSDictionary * _Nonnull json, NSString * _Nonnull key);
id _Nullable TDReadObject(NSDictionary * _Nonnull json, NSString * _Nonnull key, Class _Nonnull base);
NSArray * _Nonnull TDReadArray(NSDictionary * _Nonnull json, NSString * _Nonnull key, TDValueKind kind, Class _Nullable base);
NSArray * _Nonnull TDReadMatrix(NSDictionary * _Nonnull json, NSString * _Nonnull key, TDValueKind kind, Class _Nullable base);

void TDWriteInt32(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, int32_t value);
void TDWriteInt53(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, int64_t value);
void TDWriteInt64(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, int64_t value);
void TDWriteDouble(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, double value);
void TDWriteBool(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, BOOL value);
void TDWriteString(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, NSString * _Nullable value);
void TDWriteBytes(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, NSData * _Nullable value);

// The "@type" of a TDLib JSON object, or nil if it has none. Reads one key and decodes nothing, so a hot path can
// test the type (against a generated class's +tdTypeName or a *KindForTypeName helper) and decode only on a match.
NSString * _Nullable TDTypeNameOf(id _Nullable json);
NSString * _Nullable TDExtraOf(id _Nullable json);
NSDictionary * _Nonnull TDWithExtra(NSDictionary * _Nonnull json, NSString * _Nonnull extra);
void TDWriteObject(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, TDObject * _Nullable value);
void TDWriteArray(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, TDValueKind kind, NSArray * _Nullable value);
void TDWriteMatrix(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, TDValueKind kind, NSArray * _Nullable value);

#ifdef __cplusplus
}
#endif
