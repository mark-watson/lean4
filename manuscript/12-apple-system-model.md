# On-Device AI with Apple Foundation Models

File: `AppleSystemModel.lean`

Recent versions of macOS include an on-device language model. Scripts can call it with the `fm` command-line tool. This is the shortest program in the book. It needs no API key and no network.

## The Code

```lean
-- lean --run AppleSystemModel.lean   (macOS Apple Foundation Model)

def appleFM (prompt : String) : IO String := do
  let out ← IO.Process.output {
    cmd := "fm", args := #["respond", "--no-stream", prompt] }
  if out.exitCode != 0 then
    throw (IO.userError s!"fm failed: {out.stderr}")
  return out.stdout.trimAscii.toString

def main : IO Unit := do
  IO.println (← appleFM "what is 1 + 10?")
```

## How It Works

- `IO.Process.output` starts a program, waits for it to end, and returns a structure with three fields: `exitCode`, `stdout`, and `stderr`.
- Its argument is a structure written with braces. `cmd` is the program name and `args` is an array of arguments. Lean passes each argument to the program as written. No shell reads them, so a prompt that contains quotes or spaces is safe.
- `throw (IO.userError ...)` stops the `IO` action with an error message.
- `trimAscii` removes the newline that `fm` prints after the reply.

## Lean 4 Notes

**The `IO` type.** A value of type `IO String` is an action that produces a string when it runs. Calling `appleFM "hi"` builds the action. The action runs only when it becomes part of `main`. Inside a `do` block, `←` runs an action and gives you its result.

**`if` without `else`.** In a `do` block an `if` can stand alone. The line `if out.exitCode != 0 then throw ...` does nothing when the test is false.

**Errors.** `throw` ends the action with an error. If nothing handles the error, the program prints it and exits with a failure code. To handle one, wrap the call: `try ... catch e => ...`.

**`return`.** `return x` ends the `do` block with the value `x`. As the last line of a block it is the same as `pure x`.

**Structure arguments.** `IO.Process.output` takes one argument of type `IO.Process.SpawnArgs`. Braces build a value of that type. The fields I do not set, such as the working directory and extra environment variables, keep their defaults.

**Three forms of `main`.** Lean accepts `main : IO Unit`, `main : IO UInt32`, and `main : List String → IO UInt32`. The `UInt32` is the exit code of the program, and the list holds the command-line arguments.

## Running It

You need a Mac with Apple Intelligence turned on. The Common Lisp edition of this chapter notes that you must also accept the license for the tool with `sudo fm license`.

```text
$ lean --run AppleSystemModel.lean
11
```

## Using It

Change the prompt in `main`. To take the prompt from the command line, change the type of `main` to `List String → IO Unit`. Lean then passes the arguments that follow the file name: `lean --run AppleSystemModel.lean "your prompt"`.
