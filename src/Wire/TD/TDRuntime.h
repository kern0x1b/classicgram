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
id _Nullable TDReadObject(NSDictionary * _Nonnull json, NSString * _Nonnull key, Class _Nonnull base);
NSArray * _Nonnull TDReadArray(NSDictionary * _Nonnull json, NSString * _Nonnull key, TDValueKind kind, Class _Nullable base);
NSArray * _Nonnull TDReadMatrix(NSDictionary * _Nonnull json, NSString * _Nonnull key, TDValueKind kind, Class _Nullable base);

NSString * _Nullable TDTypeNameOf(id _Nullable json);
BOOL TDObjectIsOfClass(id _Nullable json, Class _Nonnull cls);
NSString * _Nullable TDExtraOf(id _Nullable json);
NSDictionary * _Nonnull TDWithExtra(NSDictionary * _Nonnull json, NSString * _Nonnull extra);
void TDWriteObject(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, TDObject * _Nullable value);
void TDWriteArray(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, TDValueKind kind, NSArray * _Nullable value);
void TDWriteMatrix(NSMutableDictionary * _Nonnull json, NSString * _Nonnull key, TDValueKind kind, NSArray * _Nullable value);

#ifdef __cplusplus
}
#endif
