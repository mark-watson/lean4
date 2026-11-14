# A Short Tour of Lean 4

This chapter covers the Lean you need to read the programs in this book. I ran every snippet here with Lean 4.35.0.

## Functions

`def` defines a function. Each parameter has a name and a type. The type after the last colon is the result type.

```lean
def double (n : Nat) : Nat := n * 2

def greet (name : String) (greeting : String := "Hello") : String :=
  s!"{greeting}, {name}!"
```

`Nat` is the type of natural numbers: 0, 1, 2, and up, with no size limit. A function call uses spaces, not parentheses and commas. `greeting` has a default value, so you can leave it out. `s!"..."` builds a string and inserts the value of each expression in braces.

## #eval

`#eval` runs an expression when Lean checks the file and prints the result. In VS Code you see the result next to the code.

```lean
#eval double 21                        -- 42
#eval greet "Lean"                     -- "Hello, Lean!"
#eval greet "Lean" "Goodbye"           -- "Goodbye, Lean!"
#eval greet "Lean" (greeting := "Hi")  -- "Hi, Lean!"
```

Use `#eval` the way you use a REPL in other languages. Do not leave `#eval` lines that call a paid API in a file you edit in VS Code. The editor runs them each time it checks the file.

## Lists, arrays, and tuples

```lean
def nums : List Nat := [1, 2, 3, 4]
def arr : Array Float := #[0.5, 1.5]

#eval nums.map (· * 10)                    -- [10, 20, 30, 40]
#eval nums.map fun n => n * 10             -- [10, 20, 30, 40]
#eval nums.foldl (fun acc n => acc + n) 0  -- 10
#eval arr[1]!                              -- 1.500000
#eval (3, "three").2                       -- "three"
```

A `List` is a linked list. An `Array` gives fast access by index. `fun n => n * 10` is an anonymous function, and `(· * 10)` is a shorter way to write the same function. `nums.map f` means `List.map nums f`: Lean looks up `map` in the namespace of the type of `nums`.

`arr[1]!` reads index 1 and stops the program with an error if the index is out of range. A tuple has fields `.1` and `.2`. A triple `(a, b, c)` is the pair `(a, (b, c))`, so its third part is `.2.2`.

## Structures

A structure is a record with named, typed fields.

```lean
structure Point where
  x : Float
  y : Float

def origin : Point := { x := 0.0, y := 0.0 }

def Point.norm (p : Point) : Float := (p.x * p.x + p.y * p.y).sqrt

#eval ({ x := 3.0, y := 4.0 } : Point).norm   -- 5.000000
```

I named the function `Point.norm`, so I can call it as `p.norm` on any `Point`.

## Inductive types and pattern matching

An inductive type lists every form a value can take. Each form is a constructor, and a constructor can carry data.

```lean
inductive Shape where
  | circle (radius : Float)
  | rect (width height : Float)

def area : Shape → Float
  | .circle r => 3.14159 * r * r
  | .rect w h => w * h

#eval area (.rect 2.0 3.0)   -- 6.000000
```

`area` matches on its argument. Lean requires a case for each constructor. If you delete the `.rect` line, Lean reports `Missing cases` and names the constructor you forgot.

## Option and do

Lean has no null value. A function that can fail to produce a result returns an `Option`: either `some value` or `none`.

```lean
def safeDiv (a b : Nat) : Option Nat :=
  if b = 0 then none else some (a / b)

def both (a b c : Nat) : Option Nat := do
  let x ← safeDiv a b
  let y ← safeDiv x c
  return x + y

#eval both 100 5 2   -- some 30
#eval both 100 0 2   -- none
```

Inside a `do` block, `let x ← e` runs `e` and names its result. If `e` is `none`, the whole block returns `none` and the later lines do not run. The same `do` syntax works for `Except`, which carries an error message in place of `none`, and for `IO`, which performs input and output.

## Loops and local variables

Lean functions are pure: they cannot change a variable that lives outside the function. Inside a `do` block you can still write loops and update local variables declared with `let mut`.

```lean
def sumTo (n : Nat) : Nat := Id.run do
  let mut total := 0
  for i in [0:n + 1] do
    total := total + i
  return total

#eval sumTo 100   -- 5050
```

`[0:n + 1]` is the range from 0 up to but not including `n + 1`. `Id.run` runs a `do` block that needs no effects and returns its value. Callers see `sumTo` as a pure function.

## Typing the symbols

Lean code uses Unicode symbols. In VS Code with the Lean 4 extension, type a backslash and a short name, and the editor replaces it with the symbol.

| Symbol | Type this | Meaning in this book | Plain text form |
|---|---|---|---|
| `→` | `\to` | function type | `->` |
| `←` | `\l` | run a step in a `do` block | `<-` |
| `×` | `\x` | pair type | none |
| `·` | `\.` | the argument of a short function | none |
| `≥` | `\ge` | greater than or equal | `>=` |
| `≠` | `\ne` | not equal | none |
| `⟨ ⟩` | `\<` and `\>` | build a structure from its fields | none |
| `∅` | `\empty` | an empty collection | `{}` |
| `α`, `ε` | `\a`, `\e` | names of type parameters | any name |

## Numbers

Lean has several number types, and it never converts between them for you.

```lean
#eval 7 / 2             -- 3
#eval (7 : Rat) / 2     -- (7 : Rat)/2
#eval (7 : Float) / 2   -- 3.500000
#eval (2 : Int) - 5     -- -3
#eval 2 - 5             -- 0
```

A number literal with no other hint is a `Nat`. Division on `Nat` drops the remainder, and subtraction on `Nat` stops at zero. `(7 : Rat)` is a type ascription: it tells Lean which type the literal has. `Int` has negative numbers, `Rat` has exact fractions, and `Float` is a 64-bit floating point number.

To convert, call a function: `n.toFloat` for a `Nat`, `Float.ofInt i` for an `Int`. You will see these calls in most of the programs.

## Bool and Prop

Lean has two kinds of truth. A `Bool` is a value, `true` or `false`, that a program computes. A `Prop` is a statement that can have a proof, such as `2 + 2 = 4`.

`a == b` returns a `Bool`. `a = b` is a `Prop`. For most types Lean can decide an equation by computing, so you can write either one after `if`. The programs in this book use both forms. The `example` lines need the `Prop` form, because a proof proves a statement.

## Proofs

A type in Lean can state a fact, and a value of that type is a proof of the fact. `example` asks Lean to check a proof without giving it a name. `theorem` names it.

```lean
example : double 21 = 42 := rfl
example : 2 + 2 = 4 := by decide
example : sumTo 100 = 5050 := by native_decide

theorem double_eq (n : Nat) : double n = n + n := by
  unfold double
  omega
```

`rfl` proves that two sides are equal when Lean can compute both to the same value. The word `by` starts a tactic proof. `decide` evaluates a yes-or-no claim and accepts it if the answer is yes. `native_decide` does the same with compiled code. It is faster, but you must trust the Lean compiler as well as the small proof checker. `omega` proves facts about integers and natural numbers that use only addition, comparison, and multiplication by constants.

The first three proofs each check one value. The theorem covers every `n`.

If a claim is false, the file does not compile. `example : 2 + 2 = 5 := by decide` gives this error:

```text
error: Tactic `decide` proved that the proposition
  2 + 2 = 5
is false
```

Two programs in this book use `native_decide` to check their own results at compile time.

## Programs

A program that you run has a `main` function of type `IO Unit`.

```lean
def main : IO Unit := do
  IO.println (greet "world")
```

`IO` marks code that has effects: printing, reading files, starting a process. A function whose type does not mention `IO` cannot perform them.

## A helper you will see again

`toString` prints a `Float` with six digits after the point. Six of the programs need fewer digits, so each has this helper:

```lean
def fixed (x : Float) (d : Nat := 4) : String :=
  let n := (x.abs * (10 ^ d).toFloat).round.toUInt64.toNat
  let frac := toString (n % 10 ^ d)
  let pad := "".pushn '0' (d - frac.length)
  s!"{if x < 0 then "-" else ""}{n / 10 ^ d}.{pad}{frac}"
```

It scales the number by `10 ^ d`, rounds it to a natural number `n`, and prints `n / 10 ^ d`, a point, and `n % 10 ^ d` padded with zeros on the left. Subtraction on `Nat` stops at zero, so `d - frac.length` is never negative.
