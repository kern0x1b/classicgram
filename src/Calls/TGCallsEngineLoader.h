#import <Foundation/Foundation.h>

// Loads the calls engine library from the app bundle and returns its session class,
// or Nil when it is missing or does not conform to TGCallsEngineSession.
NSString *TGCallsEnginePath(void);
Class TGCallsEngineClass(void);
