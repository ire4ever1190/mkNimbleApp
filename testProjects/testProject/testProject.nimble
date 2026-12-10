# Package

version       = "0.1.0"
author        = "Jake Leahy"
description   = "A new awesome nimble package"
license       = "MIT"
srcDir        = "src"
bin           = @["testProject"]


# Dependencies

requires "nim >= 2.2.6"
requires "anano"
requires "gh:ire4ever1190/nort"

task foo, "Test having a tas k":
  echo "Does foo"
