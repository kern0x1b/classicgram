#import <Foundation/Foundation.h>

// The codes TDLib puts on a TDError that the app acts on. TDLib uses HTTP-style numbers; the comment on each
// says what the app takes them to mean at the call sites that read them.
typedef NS_ENUM(NSInteger, TGTDLibErrorCode) {
	// Not found. The answer is "nothing there": a list has no more pages (chat list complete), a pinned message
	// or a message to jump to does not exist. Callers treat it as an empty result, not as a failure.
	TGTDLibErrorCodeNotFound = 404,
	// Flood wait. The message carries the number of seconds to wait (TGFloodWaitSecondsFromMessage).
	TGTDLibErrorCodeFlood = 429,
};
