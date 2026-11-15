# Errors You May See

These came up while I wrote the programs in this book.

## A reserved word as a name

```lean
def recall := 1
```

```text
error: unexpected token 'recall'; expected identifier
```

`recall` is a reserved word in Lean. Pick another name.

## A line that starts with a minus sign

```lean
def g : Int :=
  let a := (5 : Int)
  -1 * a
```

Lean reads this as `(5 : Int) - 1 * a` and then reports that a term is missing. Put the factors in another order, `a * -1`, or wrap the line in parentheses.

## A field of an unknown type

```lean
let avgdl := (docs.map (·.length)).sum.toFloat
```

In the BM25 program this line gave the error `Type of x is not known; cannot resolve field length`. Naming the function in full fixed it: `docs.map List.length`.

## A missing default value

`arr[i]!` must return some value when the index is out of range, before the program stops. Lean requires the element type to have an `Inhabited` instance. If you see `failed to synthesize instance of type class Inhabited`, add `deriving Inhabited` to your type.

## An import after code

```lean
def main : IO Unit := do
  IO.println "hi"

import Std.Data.HashMap
```

```text
error: invalid 'import' command, it must be used in the beginning of the file
```

Every import must come before the first declaration. Move it to the top of the file.

## An identifier from a missing import

```lean
def empty : Std.HashMap String Nat := ∅
```

```text
error(lean.unknownIdentifier): Unknown identifier `Std.HashMap`
```

Lean's core library is small. Types from `Std` need an import line; add `import Std.Data.HashMap`.

## A Nat where a Float is expected

```lean
def average (total n : Nat) : Float := total / n
```

```text
error: Type mismatch
  total / n
has type
  Nat
but is expected to have type
  Float
```

Both operands are `Nat`, so `/` returns a `Nat`. Convert one side: `total.toFloat / n.toFloat`.

## A missing match case

```lean
inductive Color where
  | red | green | blue

def name : Color → String
  | .red => "red"
```

```text
error: Missing cases:
Color.green
Color.blue
```

Add the two cases. Lean names every constructor you left out.

## A subtraction that floors at zero

```lean
#eval 2 - 5   -- 0
```

No error. Subtraction on `Nat` stops at zero, and division drops the remainder. Use `Int` or `Rat` when negative values matter, and write the type ascription.

## Summary

| Message | Cause | Fix |
|---|---|---|
| `unexpected token 'recall'; expected identifier` | reserved word as a name | choose another name |
| `term missing` after a line that starts with `-` | the minus reads as subtraction | reorder factors or add parentheses |
| `Type of x is not known; cannot resolve field length` | dot call on a function whose parameter type is unknown | name the function in full |
| `failed to synthesize instance ... Inhabited` | `arr[i]!` needs a default value | add `deriving Inhabited` |
| `invalid 'import' command` | import after code | move imports to the top |
| `Unknown identifier Std.HashMap` | missing import | add the `import` line |
| `Type mismatch ... Nat but Float` | mixed arithmetic | convert with `.toFloat` |
| `Missing cases: ...` | incomplete match | add the missing constructors |

## Reading an Error

Lean prints file, line, and column, then the message. Read the end of the message first: it names the expected type, the found type, or the missing case. The caret points at the term Lean rejected, which is often one argument rather than the whole function. Use `#check` on the name and `#eval` on a small input. A type ascription such as `(x : Float)` often fixes a message about implicit arguments, because it gives Lean the type it could not infer. Many messages point at dot notation or implicit parameters rather than at logic.

An error at check time means the file did not compile, so `lean --run` never starts. An exception at run time, such as `arr[i]!` out of range or a failed process, prints and exits. `try` and `catch` handle the second kind only.
