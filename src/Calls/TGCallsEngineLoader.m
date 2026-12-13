#import "TGCallsEngineLoader.h"

#import "TGCallsEngineSession.h"
#import <dlfcn.h>

static NSString *const TGCallsEngineLibrary = @"Frameworks/libTGCallsEngine.dylib";
static NSString *const TGCallsEngineClassName = @"TGCallsEngineSession";

NSString *TGCallsEnginePath(void) {
	return [[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:TGCallsEngineLibrary];
}

Class TGCallsEngineClass(void) {
	static Class engineClass = Nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		if (!dlopen(TGCallsEnginePath().fileSystemRepresentation, RTLD_NOW | RTLD_LOCAL)) {
			NSLog(@"TGCall: the calls engine did not load: %s", dlerror());
			return;
		}
		Class candidate = NSClassFromString(TGCallsEngineClassName);
		if ([candidate conformsToProtocol:@protocol(TGCallsEngineSession)])
			engineClass = candidate;
	});
	return engineClass;
}
