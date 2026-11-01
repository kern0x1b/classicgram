#import "tg_decode_fault_log_tests.h"
#import "TGDecodeFault.h"
#import "TGDecodeFaultLog.h"

static NSString *TGDecodeFaultLogTempPath(NSString *name) {
	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:name];
	[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
	return path;
}

static NSString *TGDecodeFaultLogRead(NSString *path) {
	return [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];
}

static NSUInteger TGDecodeFaultLogLineCount(NSString *text) {
	NSUInteger count = 0;
	for (NSString *line in [text componentsSeparatedByString:@"\n"])
		if (line.length)
			count++;
	return count;
}

TGTestOutcome TGDecodeFaultLogTestWritesEachReportedFaultOnOneLine(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *path = TGDecodeFaultLogTempPath(@"tg_decode_fault_log_write.log");
	[TGDecodeFault clear];
	[TGDecodeFault persistToPath:path];
	[TGDecodeFault reportTypeName:@"TDMessage" source:TGDecodeSourceAnswer reason:@"absent field is_outgoing\nsecond line"];
	[TGDecodeFault persistToPath:nil];

	NSString *onDisk = TGDecodeFaultLogRead(path);
	TGTestExpectTrue(&outcome, [onDisk hasSuffix:@"\n"], "a persisted fault ends its line with a newline");
	TGTestExpectEqualInteger(&outcome, TGDecodeFaultLogLineCount(onDisk), 1,
		"one reported fault is one persisted line, even when its reason spans lines");
	TGTestExpectTrue(&outcome, [onDisk rangeOfString:@"answer TDMessage: absent field is_outgoing second line (x1)"].location != NSNotFound,
		"the persisted line names the source, the type, the reason and the count");
	[TGDecodeFault clear];
	return outcome;
}

TGTestOutcome TGDecodeFaultLogTestReloadKeepsTheStoredLines(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *path = TGDecodeFaultLogTempPath(@"tg_decode_fault_log_reload.log");
	TGDecodeFaultLog *first = [[TGDecodeFaultLog alloc] initWithPath:path];
	[first appendLine:@"first"];

	TGDecodeFaultLog *reloaded = [[TGDecodeFaultLog alloc] initWithPath:path];
	TGTestExpectTrue(&outcome, [[reloaded contents] isEqualToString:@"first\n"],
		"a log opened on an existing file reads back the lines already stored");
	[reloaded appendLine:@"second"];

	TGTestExpectTrue(&outcome, [TGDecodeFaultLogRead(path) isEqualToString:@"first\nsecond\n"],
		"a line appended after reload follows the stored lines on disk");
	return outcome;
}

TGTestOutcome TGDecodeFaultLogTestCapKeepsTheNewestLinesWithinSixtyFourKilobytes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *path = TGDecodeFaultLogTempPath(@"tg_decode_fault_log_cap.log");
	TGDecodeFaultLog *log = [[TGDecodeFaultLog alloc] initWithPath:path];
	NSString *filler = [@"" stringByPaddingToLength:200 withString:@"x" startingAtIndex:0];
	for (int index = 0; index < 400; index++)
		[log appendLine:[NSString stringWithFormat:@"%04d %@", index, filler]];

	NSString *text = [log contents];
	TGTestExpectTrue(&outcome, [text lengthOfBytesUsingEncoding:NSUTF8StringEncoding] <= 64 * 1024,
		"the stored text stays within 64 KB");
	TGTestExpectTrue(&outcome, [text rangeOfString:@"0000 "].location == NSNotFound && [text rangeOfString:@"0001 "].location == NSNotFound,
		"the oldest lines are dropped first");
	NSString *newest = [NSString stringWithFormat:@"0399 %@\n", filler];
	TGTestExpectTrue(&outcome, [text hasSuffix:newest],
		"the newest line is kept at the end");
	TGTestExpectTrue(&outcome, [TGDecodeFaultLogRead(path) isEqualToString:text],
		"the file on disk is rewritten to the same capped text");
	return outcome;
}

TGTestOutcome TGDecodeFaultLogTestRepeatedFaultIsPersistedAtPowersOfTwo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *path = TGDecodeFaultLogTempPath(@"tg_decode_fault_log_counts.log");
	[TGDecodeFault clear];
	[TGDecodeFault persistToPath:path];
	for (int index = 0; index < 5; index++)
		[TGDecodeFault reportTypeName:@"TDUser" source:TGDecodeSourceAnswer reason:@"absent field is_contact"];
	[TGDecodeFault persistToPath:nil];

	NSString *onDisk = TGDecodeFaultLogRead(path);
	TGTestExpectEqualInteger(&outcome, TGDecodeFaultLogLineCount(onDisk), 3,
		"five repeats of one fault persist three lines, at the first, second and fourth occurrence");
	TGTestExpectTrue(&outcome, [onDisk rangeOfString:@"(x1)"].location != NSNotFound &&
		[onDisk rangeOfString:@"(x2)"].location != NSNotFound && [onDisk rangeOfString:@"(x4)"].location != NSNotFound,
		"the persisted counts are 1, 2 and 4");
	TGTestExpectTrue(&outcome, [onDisk rangeOfString:@"(x3)"].location == NSNotFound &&
		[onDisk rangeOfString:@"(x5)"].location == NSNotFound,
		"the other occurrences are not written, so a fault flood writes a bounded number of lines");
	[TGDecodeFault clear];
	return outcome;
}
