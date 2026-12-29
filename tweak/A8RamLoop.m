// ======================================================================
//  RAM Loop  —  the REAL prank. When ARMED, SpringBoard eats memory until
//  iOS kills it (a respring), then relaunches and does it again: a genuine
//  constant respring loop. Non-destructive (nothing is deleted) and
//  contained to SpringBoard, never a kernel panic. Recover by removing the
//  flag: the loop stops and the next launch is clean. Off by default.
//  Built by Luigi & Claude.
//
//  Arm:    touch /var/jb/tmp/.a8ram
//  Disarm: rm /var/jb/tmp/.a8ram     (recovers within one cycle)
// ======================================================================
#import <Foundation/Foundation.h>
#import <string.h>
#import <unistd.h>
#import <stdlib.h>

static NSString *const kFlag = @"/var/jb/tmp/.a8ram";

__attribute__((constructor)) static void A8RamStart(void) {
    @autoreleasepool {
        if (![[NSFileManager defaultManager] fileExistsAtPath:kFlag]) return;
    }
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
        // Let SpringBoard finish launching first, so it looks like a real boot
        // that then dies — and so SSH/other daemons get a breath each cycle.
        sleep(1);
        NSMutableArray *hold = [NSMutableArray array];
        const size_t chunk = 16 * 1024 * 1024; // 16 MB at a time
        while ([[NSFileManager defaultManager] fileExistsAtPath:kFlag]) {
            void *p = malloc(chunk);
            if (p) { memset(p, 0xA8, chunk); [hold addObject:[NSValue valueWithPointer:p]]; }
            usleep(120000); // ~0.12s between chunks -> climbs until jetsam kills us
        }
        // Flag removed before we were killed: let go of it all and settle down.
        for (NSValue *v in hold) { void *p = [v pointerValue]; if (p) free(p); }
    });
}
