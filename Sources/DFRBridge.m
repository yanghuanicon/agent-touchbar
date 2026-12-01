#import "DFRBridge.h"
#import <dlfcn.h>
#import <libproc.h>
#import <objc/message.h>
#import <stdlib.h>
#import <string.h>
#import <sys/sysctl.h>

typedef void (*DFRSetPresenceFn)(NSTouchBarItemIdentifier, BOOL);
typedef void (*DFRShowsCloseBoxFn)(BOOL);

static void *sDFRHandle = NULL;
static DFRSetPresenceFn sSetPresence = NULL;
static DFRShowsCloseBoxFn sShowsCloseBox = NULL;

static void ATBLoadDFRIfNeeded(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sDFRHandle = dlopen("/System/Library/PrivateFrameworks/DFRFoundation.framework/DFRFoundation", RTLD_LAZY);
        if (sDFRHandle) {
            sSetPresence = (DFRSetPresenceFn)dlsym(sDFRHandle, "DFRElementSetControlStripPresenceForIdentifier");
            sShowsCloseBox = (DFRShowsCloseBoxFn)dlsym(sDFRHandle, "DFRSystemModalShowsCloseBoxWhenFrontMost");
        }
    });
}

BOOL ATBIsDFRAvailable(void) {
    ATBLoadDFRIfNeeded();
    return (sSetPresence != NULL);
}

void ATBSetSystemModalShowsCloseBox(BOOL show) {
    ATBLoadDFRIfNeeded();
    if (sShowsCloseBox) {
        sShowsCloseBox(show);
    }
}

void ATBAddSystemTrayItem(NSTouchBarItem *item) {
    SEL sel = NSSelectorFromString(@"addSystemTrayItem:");
    if ([NSTouchBarItem respondsToSelector:sel]) {
        ((void (*)(id, SEL, id))objc_msgSend)([NSTouchBarItem class], sel, item);
    }
}

void ATBRemoveSystemTrayItem(NSTouchBarItem *item) {
    SEL sel = NSSelectorFromString(@"removeSystemTrayItem:");
    if ([NSTouchBarItem respondsToSelector:sel]) {
        ((void (*)(id, SEL, id))objc_msgSend)([NSTouchBarItem class], sel, item);
    }
}

void ATBSetControlStripPresence(NSTouchBarItemIdentifier identifier, BOOL present) {
    ATBLoadDFRIfNeeded();
    if (sSetPresence) {
        sSetPresence(identifier, present);
    }
}

void ATBPresentSystemModalTouchBar(NSTouchBar *touchBar, NSTouchBarItemIdentifier identifier) {
    SEL sel = NSSelectorFromString(@"presentSystemModalTouchBar:systemTrayItemIdentifier:");
    if ([NSTouchBar respondsToSelector:sel]) {
        ((void (*)(id, SEL, id, id))objc_msgSend)([NSTouchBar class], sel, touchBar, identifier);
        return;
    }
    SEL legacySel = NSSelectorFromString(@"presentSystemModalFunctionBar:systemTrayItemIdentifier:");
    if ([NSTouchBar respondsToSelector:legacySel]) {
        ((void (*)(id, SEL, id, id))objc_msgSend)([NSTouchBar class], legacySel, touchBar, identifier);
    }
}

void ATBDismissSystemModalTouchBar(NSTouchBar *touchBar) {
    SEL sel = NSSelectorFromString(@"dismissSystemModalTouchBar:");
    if ([NSTouchBar respondsToSelector:sel]) {
        ((void (*)(id, SEL, id))objc_msgSend)([NSTouchBar class], sel, touchBar);
        return;
    }
    SEL legacySel = NSSelectorFromString(@"dismissSystemModalFunctionBar:");
    if ([NSTouchBar respondsToSelector:legacySel]) {
        ((void (*)(id, SEL, id))objc_msgSend)([NSTouchBar class], legacySel, touchBar);
    }
}

static BOOL ATBProcArgsContain(pid_t pid, const char *needle) {
    int mib[3] = {CTL_KERN, KERN_PROCARGS2, pid};
    char buf[4096];
    size_t size = sizeof(buf) - 1;
    if (sysctl(mib, 3, buf, &size, NULL, 0) != 0 || size <= sizeof(int)) {
        return NO;
    }
    buf[size] = '\0';
    for (size_t i = sizeof(int); i < size; i++) {
        if (buf[i] == '\0') buf[i] = ' ';
    }
    const char *args = buf + sizeof(int);
    if (strstr(args, "ChatGPT for Chrome") != NULL || strstr(args, "chrome-extension") != NULL) {
        return NO;
    }
    return strstr(args, needle) != NULL;
}

static BOOL ATBIsClaudeVersionBinary(pid_t pid, const char *nameBuf) {
    // Claude Code 2.x 原生二进制名为版本号（如 "2.1.321"），路径为 ~/.local/share/claude/versions/<ver>
    if (nameBuf[0] < '0' || nameBuf[0] > '9') {
        return NO;
    }
    char pathBuf[PROC_PIDPATHINFO_MAXSIZE];
    if (proc_pidpath(pid, pathBuf, (uint32_t)sizeof(pathBuf)) <= 0) {
        return NO;
    }
    return strstr(pathBuf, "/claude/versions/") != NULL || strstr(pathBuf, "/claude-code/") != NULL;
}

void ATBCountAgentProcesses(int *claudeCount, int *agyCount, int *antigravityAppCount, int *codexCount) {
    int cClaude = 0, cAgy = 0, cAgyApp = 0, cCodex = 0;

    int estimated = proc_listallpids(NULL, 0);
    if (estimated > 0) {
        int capacity = estimated + 64;
        pid_t *pids = (pid_t *)malloc(sizeof(pid_t) * (size_t)capacity);
        if (pids) {
            int bytes = proc_listallpids(pids, (int)(sizeof(pid_t) * (size_t)capacity));
            int count = bytes / (int)sizeof(pid_t);
            char nameBuf[256];
            for (int i = 0; i < count; i++) {
                pid_t pid = pids[i];
                if (pid <= 0) continue;
                int len = proc_name(pid, nameBuf, (uint32_t)sizeof(nameBuf));
                if (len <= 0) continue;
                if (strcmp(nameBuf, "claude") == 0 || ATBIsClaudeVersionBinary(pid, nameBuf)) {
                    cClaude++;
                } else if (strcmp(nameBuf, "agy") == 0) {
                    cAgy++;
                } else if (strcmp(nameBuf, "Antigravity") == 0) {
                    cAgyApp++;
                } else if (strcmp(nameBuf, "codex") == 0) {
                    cCodex++;
                } else if (strcmp(nameBuf, "node") == 0) {
                    if (ATBProcArgsContain(pid, "bin/codex")) {
                        cCodex++;
                    } else if (ATBProcArgsContain(pid, "bin/claude") || ATBProcArgsContain(pid, "claude-code")) {
                        cClaude++;
                    }
                }
            }
            free(pids);
        }
    }

    if (claudeCount) *claudeCount = cClaude;
    if (agyCount) *agyCount = cAgy;
    if (antigravityAppCount) *antigravityAppCount = cAgyApp;
    if (codexCount) *codexCount = cCodex;
}
