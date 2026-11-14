-- lean --run AppleSystemModel.lean   (macOS Apple Foundation Model)

def appleFM (prompt : String) : IO String := do
  let out ← IO.Process.output {
    cmd := "fm", args := #["respond", "--no-stream", prompt] }
  if out.exitCode != 0 then
    throw (IO.userError s!"fm failed: {out.stderr}")
  return out.stdout.trimAscii.toString

def main : IO Unit := do
  IO.println (← appleFM "what is 1 + 10?")
