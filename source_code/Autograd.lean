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
