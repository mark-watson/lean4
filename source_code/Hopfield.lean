-- lean --run Hopfield.lean   (Hopfield associative neural network)

abbrev Pattern := Array Int
abbrev Weights := Array (Array Int)

-- Hebbian learning: w[i][j] sums p[i] * p[j] over all patterns,
-- with a zero diagonal.
def train (patterns : List Pattern) (size : Nat) : Weights :=
  Array.ofFn (n := size) fun i =>
    Array.ofFn (n := size) fun j =>
      if i.val = j.val then 0
      else patterns.foldl (fun acc p => acc + p[i.val]! * p[j.val]!) 0

-- Asynchronous update: each unit takes the sign of its weighted input.
def hopfieldRecall (w : Weights) (input : Pattern) (steps : Nat := 5) :
    Pattern := Id.run do
  let n := input.size
  let mut state := input
  for _ in [0:steps] do
    for i in [0:n] do
      let sum := (List.range n).foldl
        (fun acc j => acc + w[i]![j]! * state[j]!) 0
      state := state.set! i (if sum ≥ 0 then 1 else -1)
  return state

def energy (w : Weights) (state : Pattern) : Float :=
  let n := state.size
  let sum := (List.range n).foldl (init := (0 : Int)) fun acc i =>
    (List.range n).foldl (init := acc) fun acc j =>
      acc + w[i]![j]! * state[i]! * state[j]!
  Float.ofInt sum * -0.5

def fixed (x : Float) (d : Nat := 1) : String :=
  let n := (x.abs * (10 ^ d).toFloat).round.toUInt64.toNat
  let frac := toString (n % 10 ^ d)
  let pad := "".pushn '0' (d - frac.length)
  s!"{if x < 0 then "-" else ""}{n / 10 ^ d}.{pad}{frac}"

def showPattern (pat : Pattern) (width : Nat := 4) : IO Unit := do
  for i in [0:pat.size] do
    IO.print (if pat[i]! == 1 then "# " else ". ")
    if (i + 1) % width == 0 then IO.println ""

def patternX : Pattern := #[ 1, -1, -1,  1,
                            -1,  1,  1, -1,
                            -1,  1,  1, -1,
                             1, -1, -1,  1]

def patternO : Pattern := #[ 1,  1,  1,  1,
                             1, -1, -1,  1,
                             1, -1, -1,  1,
                             1,  1,  1,  1]

def weights : Weights := train [patternX, patternO] 16

-- patternX with bits 0, 5 and 10 flipped
def noisy : Pattern :=
  [0, 5, 10].foldl (fun p i => p.set! i (-p[i]!)) patternX

-- Checked when the file compiles: the network recovers the pattern.
example : hopfieldRecall weights noisy = patternX := by native_decide

def main : IO Unit := do
  let recalled := hopfieldRecall weights noisy
  let e (p : Pattern) := fixed (energy weights p)
  IO.println s!"Original Pattern 'X' (Energy: {e patternX}):"
  showPattern patternX
  IO.println s!"\nNoisy Pattern with 3 bit-flips (Energy: {e noisy}):"
  showPattern noisy
  IO.println s!"\nRecalled Associative Memory (Energy: {e recalled}):"
  showPattern recalled
  IO.println s!"\nRecovered perfectly? {recalled == patternX}"
