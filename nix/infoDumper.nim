# Small script to dump info from a nimble file without needing to to use `nimble dump` (which requires dependencies to be
# installed)

import std/[json, paths, files]
import system/nimscript except task

let file = Path"@NIMBLE_FILE"

# Include some exports that nimbscriptapi has.
# https://github.com/nim-lang/nimble/blob/master/src/nimblepkg/nimscriptapi.nim
# They dont need to be real, they just need to exst

const
  commandLineParams*: seq[string] = @[]

# Define task, otherwise it just echos out all the tasks
template task*(args: varargs[untyped]): untyped = discard

# Extra sugar nimble has
template before*(action: untyped, body: untyped): untyped = discard
template after*(action: untyped, body: untyped): untyped = discard

include "@NIMBLE_FILE"

echo %*{
  "name": $file.splitFile().name,
  "version": version,
  "binDir": binDir,
  "srcDir": srcDir,
  "bin": bin,
  "license": license,
  "desc": description,
  "author": author
}
