#import <Foundation/Foundation.h>
#import <signal.h>
#import <execinfo.h>
#import <unistd.h>
#import <fcntl.h>
#import <string.h>
#import <sys/stat.h>
#import <sys/utsname.h>
#import "TSAppDelegate.h"
#import "TSUtil.h"

NSUserDefaults* trollStoreUserDefaults(void)
{
	return [[NSUserDefaults alloc] initWithSuiteName:[NSHomeDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"Library/Preferences/%@.plist", APP_ID]]];
}

// ---- iOS 27 launch probes ------------------------------------------------
// The app writes a short trail of what happened during launch to two places
// (the Preferences one is what TrollTerminus shows in its TrollStore panel,
// /tmp is the fallback). Plain POSIX writes (O_APPEND) so the same function
// is safe to call from a signal handler.

#define TSL_LOG_MAX_FDS 4
static int gTSLLogFds[TSL_LOG_MAX_FDS];
static int gTSLLogFdCount = 0;

static void TSLLogOpen(void)
{
	if (gTSLLogFdCount > 0) return;
	const char* paths[] = {
		"/var/mobile/Library/Preferences/tslite-launch.log",
		"/tmp/tslite-launch.log",
		NULL
	};
	for (int i = 0; paths[i]; i++) {
		int fd = open(paths[i], O_WRONLY | O_CREAT | O_APPEND, 0644);
		if (fd >= 0) gTSLLogFds[gTSLLogFdCount++] = fd;
	}
}

static void TSLLogWriteRaw(const char* text, size_t len)
{
	if (!text || len == 0) return;
	TSLLogOpen();
	for (int i = 0; i < gTSLLogFdCount; i++) {
		write(gTSLLogFds[i], text, len);
	}
}

static void TSLLaunchLogV(NSString* message)
{
	@autoreleasepool {
		NSDateFormatter* fmt = [[NSDateFormatter alloc] init];
		fmt.dateFormat = @"HH:mm:ss.SSS";
		NSString* line = [NSString stringWithFormat:@"[%@] %@\n", [fmt stringFromDate:[NSDate date]], message ?: @""];
		NSData* data = [line dataUsingEncoding:NSUTF8StringEncoding];
		if (data) TSLLogWriteRaw((const char*)data.bytes, data.length);
		NSLog(@"[TTL] %@", message);
	}
}

void TSLLaunchLog(NSString* message)
{
	TSLLaunchLogV(message);
}

static void TSLCrashSignalHandler(int sig, siginfo_t* info, void* ucontext)
{
	char header[160];
	int n = snprintf(header, sizeof(header), "\n!!! CRASH signal %d (%s) addr=%p\n", sig, strsignal(sig), info ? info->si_addr : NULL);
	if (n > 0) TSLLogWriteRaw(header, (size_t)n);
	void* frames[48];
	int count = backtrace(frames, 48);
	if (count > 0 && gTSLLogFdCount > 0) backtrace_symbols_fd(frames, count, gTSLLogFds[0]);
	signal(sig, SIG_DFL);
	raise(sig);
}

static void TSLExceptionHandler(NSException* exception)
{
	@autoreleasepool {
		NSString* text = [NSString stringWithFormat:@"\n!!! NSException %@: %@\n%@\n",
			exception.name ?: @"?", exception.reason ?: @"?",
			[[exception callStackSymbols] componentsJoinedByString:@"\n"] ?: @""];
		NSData* data = [text dataUsingEncoding:NSUTF8StringEncoding];
		if (data) TSLLogWriteRaw((const char*)data.bytes, data.length);
	}
}

static void TSLInstallCrashHandlers(void)
{
	NSSetUncaughtExceptionHandler(&TSLExceptionHandler);
	struct sigaction sa;
	memset(&sa, 0, sizeof(sa));
	sa.sa_sigaction = TSLCrashSignalHandler;
	sa.sa_flags = SA_SIGINFO | SA_RESETHAND;
	sigemptyset(&sa.sa_mask);
	int signals[] = { SIGSEGV, SIGBUS, SIGABRT, SIGILL, SIGTRAP, SIGFPE, SIGSYS };
	for (size_t i = 0; i < sizeof(signals) / sizeof(signals[0]); i++) {
		sigaction(signals[i], &sa, NULL);
	}
}

int main(int argc, char *argv[]) {
	@autoreleasepool {
		TSLLogOpen();
		TSLInstallCrashHandlers();

		NSBundle* bundle = [NSBundle mainBundle];
		NSDictionary* info = bundle.infoDictionary;
		NSProcessInfo* pi = [NSProcessInfo processInfo];
		struct utsname uts;
		uname(&uts);
		TSLLaunchLogV([NSString stringWithFormat:@"=== TrollStore Lite %@ (%@) launch pid=%d uid=%d iOS=%@ device=%s",
			info[@"CFBundleShortVersionString"] ?: @"?", info[@"CFBundleVersion"] ?: @"?",
			getpid(), getuid(), pi.operatingSystemVersionString ?: @"?", uts.machine]);
		TSLLaunchLogV([NSString stringWithFormat:@"bundle=%@ executable=%@", bundle.bundlePath, [NSProcessInfo processInfo].processName ?: @"?"]);

		@try {
			chineseWifiFixup();
		} @catch (NSException* e) {
			TSLLaunchLogV([NSString stringWithFormat:@"chineseWifiFixup threw: %@", e]);
		}

		TSLLaunchLogV(@"calling UIApplicationMain");
		int ret = UIApplicationMain(argc, argv, nil, NSStringFromClass(TSAppDelegate.class));
		TSLLaunchLogV([NSString stringWithFormat:@"UIApplicationMain returned %d", ret]);
		return ret;
	}
}
