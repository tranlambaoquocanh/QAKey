//
//  QABridge.h
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//
//  What the SwiftUI windows may ask of, and change in, the typing engine.
//

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@interface QABridge : NSObject
+ (NSInteger)option:(NSString *)key;
+ (void)setOption:(NSString *)key value:(NSInteger)value;
+ (void)resetDefaults;

/// bits 0-7 key code, 8 ⌃, 9 ⌥, 10 ⌘, 11 ⇧, 15 beep, 24-31 character; 0xFE means "no key"
+ (uint32_t)switchShortcut;
+ (void)setSwitchShortcut:(uint32_t)value;
+ (uint32_t)convertShortcut;
+ (void)setConvertShortcut:(uint32_t)value;
/// Both shortcuts stop working while a new one is being recorded.
+ (void)suspendShortcuts:(BOOL)suspend;

+ (BOOL)isTrusted;
+ (BOOL)isRunning;
+ (void)openAccessibilitySettings;
+ (void)relaunch;

+ (NSArray<NSArray<NSString *> *> *)macros;
+ (BOOL)hasMacro:(NSString *)name;
+ (void)setMacro:(NSString *)name content:(NSString *)content replacing:(nullable NSString *)oldName;
+ (void)deleteMacro:(NSString *)name;
+ (void)importMacros:(NSString *)path keepCurrent:(BOOL)keep;
+ (void)exportMacros:(NSString *)path;

/// Apps where QAKey does nothing: bundle identifiers, or paths for apps without one.
+ (NSArray<NSString *> *)excludedApps;
+ (void)setExcludedApps:(NSArray<NSString *> *)apps;

+ (NSImage *)menuBarKey:(BOOL)vietnamese;
+ (BOOL)convertClipboard;

#ifdef EXPORT_UI
+ (void)loadSavedData;
+ (NSMenu *)previewMenu;
#endif
@end

NS_ASSUME_NONNULL_END
