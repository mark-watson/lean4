import TextStats
open TextStats

def report (path : String) : IO Unit := do
  let text ← IO.FS.readFile path
  let words := tokenize text
  IO.println s!"{path}"
  IO.println s!"  words: {words.length}, distinct: {words.eraseDups.length}"
  let hash := String.ofList (Nat.toDigits 16 (fnv1a text).toNat)
  IO.println s!"  fnv1a: {hash}"
  for (w, n) in topWords words do
    IO.println s!"  {n} {w}"

def main (args : List String) : IO UInt32 := do
  if args.isEmpty then
    IO.eprintln "usage: textstats FILE..."
    return 2
  IO.println s!"host: {← hostname}"
  let mut status : UInt32 := 0
  for path in args do
    try report path
    catch e =>
      IO.eprintln s!"textstats: {path}: {e}"
      status := 1
  return status
