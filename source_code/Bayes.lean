-- lean --run Bayes.lean   (Bayesian inference)

abbrev Dist (α : Type) := List (α × Float)

def normalize (dist : Dist α) : Dist α :=
  let sum := dist.foldl (fun acc p => acc + p.2) 0.0
  dist.map fun (h, p) => (h, p / sum)

def update (dist : Dist α) (evidence : ε)
    (likelihood : α → ε → Float) : Dist α :=
  normalize (dist.map fun (h, p) => (h, p * likelihood h evidence))

-- Maximum a posteriori hypothesis
def mapHypothesis [Inhabited α] (dist : Dist α) : α :=
  match dist with
  | [] => default
  | first :: rest =>
    (rest.foldl (fun a b => if a.2 > b.2 then a else b) first).1

def fixed (x : Float) (d : Nat := 4) : String :=
  let n := (x.abs * (10 ^ d).toFloat).round.toUInt64.toNat
  let frac := toString (n % 10 ^ d)
  let pad := "".pushn '0' (d - frac.length)
  s!"{if x < 0 then "-" else ""}{n / 10 ^ d}.{pad}{frac}"

-- Demo: medical screening base-rate fallacy.
-- Disease prevalence: 1%. Test: 95% sensitivity, 5% false positives.
inductive Hypothesis where
  | hasDisease | healthy
  deriving Inhabited

instance : ToString Hypothesis where
  toString
    | .hasDisease => "has-disease"
    | .healthy => "healthy"

inductive TestResult where
  | positive | negative

def likelihood : Hypothesis → TestResult → Float
  | .hasDisease, .positive => 0.95
  | .hasDisease, .negative => 0.05
  | .healthy,    .positive => 0.05
  | .healthy,    .negative => 0.95

def showDist [ToString α] (dist : Dist α) : String :=
  ", ".intercalate (dist.map fun (h, p) => s!"{h}: {fixed p}")

def main : IO Unit := do
  let prior : Dist Hypothesis := [(.hasDisease, 0.01), (.healthy, 0.99)]
  let post1 := update prior TestResult.positive likelihood
  let post2 := update post1 TestResult.positive likelihood
  let best (d : Dist Hypothesis) := mapHypothesis d
  IO.println s!"Prior:         {showDist prior}"
  IO.println s!"After 1st (+): {showDist post1}  -> MAP: {best post1}"
  IO.println s!"After 2nd (+): {showDist post2}  -> MAP: {best post2}"
