# Automatic Differentiation

File: `Autograd.lean`

Neural network libraries compute gradients with reverse-mode automatic differentiation. The forward pass computes a value and records each operation. The backward pass visits the operations in reverse order and applies the chain rule. For `z = x y`$ and a final output `L`$:

```$
\frac{\partial L}{\partial x} = y\,\frac{\partial L}{\partial z}, \qquad \frac{\partial L}{\partial y} = x\,\frac{\partial L}{\partial z}
```

The Common Lisp version gives each node a mutable gradient field and a closure that updates the gradients of its inputs. The Lean version records the operations in an array and returns the gradients as a second array.

The demo builds this graph, with the node index in parentheses:

```text
a(0)   b(1)        c(2)
  \     /            |
   mul(3)            |
      \              /
       add(4)
         |
       relu(5) = e
```

## The Code

```lean
-- lean --run Autograd.lean   (scalar automatic differentiation DAG)

-- The graph is an array of nodes (a "tape"). A node names its inputs
-- by index. New nodes go on the end, so every node comes after its
-- inputs and one reverse pass visits each node before its inputs.

inductive Op where
  | leaf
  | add (a b : Nat)
  | mul (a b : Nat)
  | relu (a : Nat)
  deriving Inhabited

structure Node where
  data : Float
  op : Op
  deriving Inhabited

abbrev Tape := StateM (Array Node)

def push (n : Node) : Tape Nat :=
  modifyGet fun tape => (tape.size, tape.push n)

def data (i : Nat) : Tape Float := do
  return (← get)[i]!.data

def val (d : Float) : Tape Nat := push ⟨d, .leaf⟩

def vadd (a b : Nat) : Tape Nat := do
  push ⟨(← data a) + (← data b), .add a b⟩

def vmul (a b : Nat) : Tape Nat := do
  push ⟨(← data a) * (← data b), .mul a b⟩

def vrelu (a : Nat) : Tape Nat := do
  push ⟨max 0.0 (← data a), .relu a⟩

-- Returns d(root)/d(node) for every node on the tape.
def backward (tape : Array Node) (root : Nat) : Array Float := Id.run do
  let mut grad := (Array.replicate tape.size 0.0).set! root 1.0
  for k in [0:root + 1] do
    let i := root - k
    let g := grad[i]!
    match tape[i]!.op with
    | .leaf => pure ()
    | .add a b =>
      grad := grad.modify a (· + g)
      grad := grad.modify b (· + g)
    | .mul a b =>
      grad := grad.modify a (· + tape[b]!.data * g)
      grad := grad.modify b (· + tape[a]!.data * g)
    | .relu a =>
      let passed := if tape[i]!.data > 0.0 then g else 0.0
      grad := grad.modify a (· + passed)
  return grad

def fixed (x : Float) (d : Nat := 2) : String :=
  let n := (x.abs * (10 ^ d).toFloat).round.toUInt64.toNat
  let frac := toString (n % 10 ^ d)
  let pad := "".pushn '0' (d - frac.length)
  s!"{if x < 0 then "-" else ""}{n / 10 ^ d}.{pad}{frac}"

-- Demo: d = (a * b) + c,  e = relu(d)
def main : IO Unit := do
  let graph : Tape (Nat × Nat × Nat × Nat × Nat) := do
    let a ← val 2.0
    let b ← val (-3.0)
    let c ← val 10.0
    let d ← vadd (← vmul a b) c
    let e ← vrelu d
    return (a, b, c, d, e)
  let ((a, b, c, d, e), tape) := graph.run #[]
  let grad := backward tape e
  let v (i : Nat) := fixed tape[i]!.data 1
  let g (i : Nat) := fixed grad[i]!
  IO.println s!"Forward:  d = (a * b) + c = ({v a} * {v b}) + {v c}"
  IO.println s!"          d = {v d}"
  IO.println s!"          e = relu(d) = {v e}"
  IO.println "Gradients after backward:"
  IO.println s!"  de/de = {g e}"
  IO.println s!"  de/dd = {g d}"
  IO.println s!"  de/dc = {g c}  (expected 1.0)"
  IO.println s!"  de/da = {g a}  (expected b = -3.0)"
  IO.println s!"  de/db = {g b}  (expected a = 2.0)"
```

## How It Works

- An `Op` records which operation made a node and the positions of its input nodes. A `Node` holds a value and an `Op`.
- `Tape` is `StateM (Array Node)`: a computation that can read and replace an array of nodes. `StateM` passes the array from step to step, so the code does not pass it by hand.
- `push` appends a node and returns its position. `modifyGet` does both in one step: its function takes the old state and returns a result with the new state.
- `⟨d, .leaf⟩` builds a `Node` from its fields in order. Lean knows the type from the context.
- `(← data a)` runs a step inside a larger expression. `vadd` reads two values, adds them, and pushes a new node.
- `backward` needs no state type. It takes the finished array and loops from the root down to position 0. Each node adds its part to the gradients of its inputs. `grad.modify a (· + g)` adds `g` to element `a`. A node that is an input to two later nodes receives two additions, which is the chain rule for a shared value.
- The order is correct because a node can only refer to nodes pushed before it. When the loop reaches a node, every node that uses it has already added its part.
- In `main`, `graph.run #[]` runs the forward pass from an empty array and returns the node positions with the final array.

## Checking the Gradients

| Node | Value | Gradient |
|---|---|---|
| e | 4.0 | 1.0 |
| d | 4.0 | 1.0 |
| c | 10.0 | 1.0 |
| mul | -6.0 | 1.0 |
| a | 2.0 | -3.0 |
| b | -3.0 | 2.0 |

The relu passes because d is positive. The add sends its gradient to both inputs. The mul sends b times the gradient to a and a times the gradient to b, which gives -3 and 2. The printed values match the table.

The loop runs from the root down to index 0, so it visits only nodes at or before the root. A node pushed after the root keeps a zero gradient; that is correct for an unused branch but wrong if the root is not the last node on the tape. The gradient array holds one Float per node, so memory grows with the graph.

## Lean 4 Notes

**State without mutation.** `StateM σ α` is a function from a state of type `σ` to a pair: a result of type `α` and a new state. A `do` block in `StateM` joins such functions and passes the state from each to the next. Three operations reach the state:

```lean
def step : StateM Nat Nat := do
  let n ← get
  set (n + 10)
  return n * 2

#eval step.run 5   -- (10, 15)
```

`get` reads the state and `set` replaces it. `run` supplies the first state and returns the result with the last state. `modifyGet`, which `push` uses, reads and replaces in one call.

**The same syntax, another meaning.** `do`, `←`, and `return` look the same in `Option`, `Except`, `StateM`, and `IO`. Each of those types is a monad: it defines what "run this step, then the next" means. For `Option` it means stop at `none`. For `StateM` it means pass the state along. The type of the function tells you which one applies.

**Steps inside expressions.** `push ⟨(← data a) + (← data b), .add a b⟩` runs `data a` and `data b` first, in that order, and then builds the node. `(← e)` saves you two `let` lines.

**Anonymous constructors.** `⟨d, .leaf⟩` builds a value of a structure type from its fields in order. It works only where Lean already knows the type. Here the parameter of `push` is a `Node`.

**Why `deriving Inhabited`.** `tape[i]!` must have a value to return if the index is out of range. Lean takes that value from the `Inhabited` instance of `Node`, and `Node` contains an `Op`, so both need one.

**Statements in a `do` block.** `match` in `backward` picks one branch of statements. A branch must do something, so the `.leaf` case uses `pure ()`, a step with no effect. `grad := grad.modify a f` replaces element `a` with `f` applied to it.

**Taking results apart.** `let ((a, b, c, d, e), tape) := graph.run #[]` names all six parts of the result in one line.

## Running It

```text
$ lean --run Autograd.lean
Forward:  d = (a * b) + c = (2.0 * -3.0) + 10.0
          d = 4.0
          e = relu(d) = 4.0
Gradients after backward:
  de/de = 1.00
  de/dd = 1.00
  de/dc = 1.00  (expected 1.0)
  de/da = -3.00  (expected b = -3.0)
  de/db = 2.00  (expected a = 2.0)
```

## Using It

Add operations such as `sub`, `div`, and `tanh`: add a constructor to `Op`, a function that pushes the node, and a case in `backward`. Lean reports `Missing cases` in `backward` until you add the case. With `vadd`, `vmul`, and an activation function you can build one neuron, compute the gradient of a loss, and write a small training loop.
