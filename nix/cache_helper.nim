import std/[algorithm, os, strutils]
import nimblepkg/download
import nimblepkg/nimbledatafile
import nimblepkg/options
import nimblepkg/packagemetadatafile
import nimblepkg/sha1hashes
import nimblepkg/version

proc cachePath(pkgCache, url, version, revision: string) =
  var opts = initOptions()
  opts.pkgCachePath = pkgCache
  let verRange = newVersion(version).toVersionRange()
  let rev = initSha1Hash(revision)
  echo getCacheDownloadDir(url, verRange, opts, rev)

proc cleanMetadata(depsDir, projectDir: string) =
  var opts = initOptions()

  for path in walkDirRec(depsDir):
    if path.extractFilename == "nimblemeta.json" and fileExists(path):
      var metadata = loadMetaData(path.parentDir, true, opts)
      metadata.files.sort()
      saveMetaData(metadata, path.parentDir, changeRoots = false)
      # jq, used by the original cleanup, terminates its output with a newline.
      writeFile(path, readFile(path) & "\n")

  let nimbleDataPath = depsDir / nimbleDataFileName
  if fileExists(nimbleDataPath):
    writeFile(nimbleDataPath, readFile(nimbleDataPath).replace(projectDir, "/project"))

case paramStr(1)
of "cache-path":
  if paramCount() != 5:
    quit "usage: nimble-cache-helper cache-path PACKAGE_CACHE URL VERSION REVISION"
  cachePath(paramStr(2), paramStr(3), paramStr(4), paramStr(5))
of "clean-metadata":
  if paramCount() != 3:
    quit "usage: nimble-cache-helper clean-metadata DEPS_DIR PROJECT_DIR"
  cleanMetadata(paramStr(2), paramStr(3))
else:
  quit "usage: nimble-cache-helper cache-path|clean-metadata ..."
