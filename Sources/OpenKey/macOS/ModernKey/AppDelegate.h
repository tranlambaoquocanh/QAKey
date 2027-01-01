//
//  AppDelegate.h
//  ModernKey
//
//  Created by Tuyen on 1/18/19.
//  Copyright © 2019 Tuyen Mai. All rights reserved.
//

#import <Cocoa/Cocoa.h>

#define OPENKEY_BUNDLE @"com.tuyenmai.openkey" //the original app, must not run at the same time
#define QAKEY_BUNDLE @"local.qakey.app"

@interface AppDelegate : NSObject <NSApplicationDelegate>

///First launch defaults, then everything the typing engine needs.
-(void)loadSavedData;
-(NSMenu*)createMenu;
-(void)fillData;

-(void)onImputMethodChanged:(BOOL)willNotify;
-(void)onInputMethodSelected;
-(void)onInputTypeSelectedIndex:(int)index;
-(void)onCodeTableChanged:(int)index;

-(void)setRunOnStartup:(BOOL)val;
-(void)loadDefaultConfig;
-(void)showIconOnDock:(BOOL)val;
///0 follows macOS, 1 is light, 2 is dark
-(void)applyAppearance;

-(void)onControlPanelSelected;
-(void)onQuickConvert;
-(void)setQuickConvertString;
-(BOOL)updateExcludedApp;
-(void)showSwitchPopup;

@end
