SHELL := /bin/bash

FLUTTER ?= flutter
ifneq ($(wildcard /Applications/Xcode.app/Contents/Developer),)
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer
endif

APP := build/macos/Build/Products/Release/LyricFlow.app
PKG := $(CURDIR)/LyricFlow.pkg

.PHONY: help run dev start build package check

help:
	@printf '%s\n' \
	  'make run      开发启动，支持 Flutter 热重载' \
	  'make start    打开上次构建的发布版，首次自动构建' \
	  'make build    构建发布版并打包为 Apple PKG' \
	  'make package  构建并打包为 $(PKG)' \
	  'make check    运行静态分析和测试'

run dev:
	$(FLUTTER) run -d macos

start:
	@if [[ ! -x "$(APP)/Contents/MacOS/LyricFlow" ]]; then $(MAKE) build; fi
	open "$(APP)"

build:
	$(FLUTTER) build macos --release $(if $(BUILD_NAME),--build-name=$(BUILD_NAME)) $(if $(BUILD_NUMBER),--build-number=$(BUILD_NUMBER))
	# Flutter 增量构建可能更新内层框架，最后重新签署外层应用。
	codesign --force --sign - "$(APP)"
	codesign --verify --deep --strict "$(APP)"
	bash tool/pkg.sh "$(APP)" "$(PKG)"
	@echo "应用已生成  $(APP)"
	@echo "安装包已生成  $(PKG)"

package: build

check:
	dart tool/check_source_size.dart
	$(FLUTTER) pub get
	$(FLUTTER) analyze --no-pub
	$(FLUTTER) test --no-pub
