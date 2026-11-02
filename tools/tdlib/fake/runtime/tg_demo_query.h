#import <Foundation/Foundation.h>
#import "tg_demo_index.h"

NSString *TGDemoKeyText(id value);
id TGDemoPath(id root, NSString *path);
NSArray<NSDictionary *> *TGDemoSort(NSArray<NSDictionary *> *items, NSArray<NSArray *> *keys);
NSDictionary *TGDemoAnswerList(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request);
NSDictionary *TGDemoEntity(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request);
NSDictionary *TGDemoOwned(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request);
NSDictionary *TGDemoTable(TGDemoIndex *index, NSString *table, id key, NSString *what, BOOL unmocked);
NSDictionary *TGDemoFound(NSDictionary *value, NSString *what);
NSDictionary *TGDemoDerive(TGDemoIndex *index, NSDictionary *rule, NSDictionary *request);
NSArray<NSDictionary *> *TGDemoAnnounce(TGDemoIndex *index, NSDictionary *rule, NSDictionary *request, NSMutableDictionary *announced);
NSDictionary<NSString *, NSArray<NSString *> *> *TGDemoEntityKeys(void);
NSDictionary *TGDemoStoreRules(void);
NSArray<NSString *> *TGDemoWorldFileNames(void);
NSArray<NSString *> *TGDemoDigitFields(void);
NSString *TGDemoMembersFileName(id chatID);
