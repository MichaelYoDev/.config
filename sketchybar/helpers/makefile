AGENDA_APP := bin/SketchyBarAgenda.app
AGENDA_EXEC := $(AGENDA_APP)/Contents/MacOS/SketchyBarAgenda
FOCUS_APP := bin/SketchyBarFocus.app
FOCUS_EXEC := $(FOCUS_APP)/Contents/MacOS/SketchyBarFocus

.DELETE_ON_ERROR:

all: $(AGENDA_EXEC) $(FOCUS_EXEC)
	(cd event_providers && $(MAKE)) >/dev/null
	(cd menus && $(MAKE)) >/dev/null

$(AGENDA_EXEC): agenda/main.swift agenda/Info.plist
	mkdir -p "$(AGENDA_APP)/Contents/MacOS"
	cp agenda/Info.plist "$(AGENDA_APP)/Contents/Info.plist"
	/usr/bin/swiftc -parse-as-library -O agenda/main.swift -o "$@"
	/usr/bin/codesign --force --sign - "$(AGENDA_APP)"

$(FOCUS_EXEC): focus/main.swift focus/Info.plist
	mkdir -p "$(FOCUS_APP)/Contents/MacOS"
	cp focus/Info.plist "$(FOCUS_APP)/Contents/Info.plist"
	/usr/bin/swiftc -O focus/main.swift -o "$@"
	/usr/bin/codesign --force --sign - "$(FOCUS_APP)"
