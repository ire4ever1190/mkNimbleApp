# This is just an example to get you started. A typical binary package
# uses this file as the main entry point of the application.

when defined(customFlag):
  import nort

when isMainModule:
  echo("Hello, World!")
