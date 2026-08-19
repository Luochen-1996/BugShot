PREFIX ?= /Applications
DERIVED := DerivedData
APP := $(DERIVED)/Build/Products/Release/BugShot.app
SIGNING := CODE_SIGN_IDENTITY="" CODE_SIGNING_ALLOWED=NO

.PHONY: build install zip dmg open clean

build:
	xcodebuild -project BugShot.xcodeproj -scheme BugShot -configuration Release \
		-derivedDataPath "$(DERIVED)" \
		$(SIGNING) \
		build

install: build
	rm -rf "$(PREFIX)/BugShot.app"
	cp -R "$(APP)" "$(PREFIX)/BugShot.app"
	xattr -cr "$(PREFIX)/BugShot.app"
	open "$(PREFIX)/BugShot.app"

zip: build
	mkdir -p dist
	rm -f dist/BugShot.zip
	ditto -c -k --keepParent "$(APP)" dist/BugShot.zip
	@echo "wrote dist/BugShot.zip"

dmg: zip
	rm -rf dist/dmg
	mkdir -p dist/dmg
	cp -R "$(APP)" dist/dmg/BugShot.app
	ln -s /Applications dist/dmg/Applications
	rm -f dist/BugShot.dmg
	hdiutil create -volname BugShot -srcfolder dist/dmg -ov -format UDZO dist/BugShot.dmg
	@echo "wrote dist/BugShot.dmg"

open: install

clean:
	rm -rf "$(DERIVED)" dist
