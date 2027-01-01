AGENDA_APP := bin/SketchyBarAgenda.app
AGENDA_EXEC := $(AGENDA_APP)/Contents/MacOS/SketchyBarAgenda

.DELETE_ON_ERROR:

all: $(AGENDA_EXEC)
	(cd event_providers && $(MAKE)) >/dev/null
	(cd menus && $(MAKE)) >/dev/null

$(AGENDA_EXEC): agenda/main.swift agenda/Info.plist
	mkdir -p "$(AGENDA_APP)/Contents/MacOS"
	cp agenda/Info.plist "$(AGENDA_APP)/Contents/Info.plist"
	/usr/bin/swiftc -parse-as-library -O agenda/main.swift -o "$@"
	/usr/bin/codesign --force --sign - "$(AGENDA_APP)"
