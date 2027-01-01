APPLE_MENU_APP := bin/SketchyBarAppleMenu.app
APPLE_MENU_EXEC := $(APPLE_MENU_APP)/Contents/MacOS/menus

.PHONY: all
.DELETE_ON_ERROR:
all: bin/menus $(APPLE_MENU_EXEC)

bin/menus: menus.c | bin
	clang -std=c99 -O3 -F/System/Library/PrivateFrameworks/ -framework Carbon -framework SkyLight $< -o $@

$(APPLE_MENU_EXEC): bin/menus ../apple-menu.plist
	mkdir -p "$(APPLE_MENU_APP)/Contents/MacOS"
	cp ../apple-menu.plist "$(APPLE_MENU_APP)/Contents/Info.plist"
	cp bin/menus "$@"
	/usr/bin/codesign --force --sign - "$(APPLE_MENU_APP)"

bin:
	mkdir bin
