-- lean --run Lightpanda.lean   (needs the lightpanda binary on PATH)

-- dump is one of: html, markdown, semantic_tree, semantic_tree_text
def lightpanda (url : String) (dump : String := "html") : IO String := do
  let out ← IO.Process.output {
    cmd := "lightpanda"
    args := #["fetch", "--dump", dump, "--log_level", "warn", url] }
  if out.exitCode != 0 then
    throw (IO.userError s!"lightpanda failed: {out.stderr}")
  return out.stdout

def links (html : String) : List String :=
  (html.splitOn "href=\"").drop 1 |>.map fun rest =>
    String.ofList (rest.toList.takeWhile (· ≠ '"'))

def main : IO Unit := do
  IO.println (← lightpanda "https://markwatson.com/" "markdown")
  IO.println (links (← lightpanda "https://markwatson.com/"))
