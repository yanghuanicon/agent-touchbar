#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

BOOL ATBIsDFRAvailable(void);
void ATBSetSystemModalShowsCloseBox(BOOL show);
void ATBAddSystemTrayItem(NSTouchBarItem *item);
void ATBRemoveSystemTrayItem(NSTouchBarItem *item);
void ATBSetControlStripPresence(NSTouchBarItemIdentifier identifier, BOOL present);
void ATBPresentSystemModalTouchBar(NSTouchBar *touchBar, NSTouchBarItemIdentifier identifier);
void ATBDismissSystemModalTouchBar(NSTouchBar *touchBar);

/// 使用 macOS 原生 libproc 在进程内直接统计四个目标进程数量（0 子进程、耗时 <0.3ms）
void ATBCountAgentProcesses(int *claudeCount, int *agyCount, int *antigravityAppCount, int *codexCount);

NS_ASSUME_NONNULL_END
