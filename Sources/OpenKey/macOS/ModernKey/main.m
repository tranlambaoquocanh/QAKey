//
//  main.m
//  ModernKey
//
//  Created by Tuyen on 1/18/19.
//  Copyright © 2019 Tuyen Mai. All rights reserved.
//

#import <Cocoa/Cocoa.h>
#import "AppDelegate.h"
#ifdef EXPORT_UI
#import "QAKey-Swift.h"
#endif

///Never on screen unless the Dock icon is on, but ⌘C, ⌘V, ⌘W… come from here.
static NSMenu *mainMenu(AppDelegate *delegate) {
    NSMenu *bar = [NSMenu new];
    NSMenu *(^add)(NSString *) = ^(NSString *title) {
        NSMenu *menu = [[NSMenu alloc] initWithTitle:title];
        [bar addItemWithTitle:title action:nil keyEquivalent:@""].submenu = menu;
        return menu;
    };
    NSMenu *app = add(@"QAKey");
    [app addItemWithTitle:@"Cài đặt…" action:@selector(onControlPanelSelected) keyEquivalent:@","].target = delegate;
    [app addItem:[NSMenuItem separatorItem]];
    [app addItemWithTitle:@"Ẩn QAKey" action:@selector(hide:) keyEquivalent:@"h"];
    [app addItemWithTitle:@"Thoát QAKey" action:@selector(terminate:) keyEquivalent:@"q"];
    NSMenu *edit = add(@"Sửa");
    [edit addItemWithTitle:@"Hoàn tác" action:NSSelectorFromString(@"undo:") keyEquivalent:@"z"];
    [edit addItemWithTitle:@"Làm lại" action:NSSelectorFromString(@"redo:") keyEquivalent:@"Z"];
    [edit addItem:[NSMenuItem separatorItem]];
    [edit addItemWithTitle:@"Cắt" action:@selector(cut:) keyEquivalent:@"x"];
    [edit addItemWithTitle:@"Sao chép" action:@selector(copy:) keyEquivalent:@"c"];
    [edit addItemWithTitle:@"Dán" action:@selector(paste:) keyEquivalent:@"v"];
    [edit addItemWithTitle:@"Chọn tất cả" action:@selector(selectAll:) keyEquivalent:@"a"];
    NSMenu *window = add(@"Cửa sổ");
    [window addItemWithTitle:@"Đóng" action:@selector(performClose:) keyEquivalent:@"w"];
    [window addItemWithTitle:@"Thu nhỏ" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
    NSApp.windowsMenu = window;
    return bar;
}

int main(int argc, const char * argv[]) {
    @autoreleasepool {
        static AppDelegate *delegate; //NSApp does not keep its delegate alive
        delegate = [AppDelegate new];
        [NSApplication sharedApplication];
        NSApp.mainMenu = mainMenu(delegate);
#ifdef EXPORT_UI
        extern AppDelegate *appDelegate;
        appDelegate = delegate;
        [ExportUI run];
#else
        NSApp.delegate = delegate;
        [NSApp run];
#endif
    }
    return 0;
}
