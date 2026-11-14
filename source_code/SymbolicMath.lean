-- lean --run SymbolicMath.lean   (symbolic polynomial calculus)

-- A polynomial is a list of (exponent, coefficient) terms with
-- descending exponents, like terms combined and zeros dropped.
-- 3x^2 - x + 5 = [(2, 3), (1, -1), (0, 5)]

abbrev Poly := List (Nat × Rat)

def normalize (terms : List (Nat × Rat)) : Poly :=
  let sorted := terms.mergeSort (fun a b => a.1 ≥ b.1)
  let merged := sorted.foldr (init := ([] : Poly)) fun (e, c) acc =>
    match acc with
    | (e', c') :: rest =>
      if e = e' then (e, c + c') :: rest else (e, c) :: acc
    | [] => [(e, c)]
  merged.filter (·.2 ≠ 0)

-- poly [3, -1, 5] is 3x^2 - x + 5
def poly (coefs : List Rat) : Poly :=
  normalize (coefs.reverse.zipIdx.map fun (c, e) => (e, c))

def Poly.add (p q : Poly) : Poly := normalize (p ++ q)

def Poly.scale (p : Poly) (k : Rat) : Poly :=
  normalize (p.map fun (e, c) => (e, k * c))

def Poly.sub (p q : Poly) : Poly := p.add (q.scale (-1))

-- none for the zero polynomial
def Poly.degree (p : Poly) : Option Nat := p.head?.map (·.1)

def Poly.eval (p : Poly) (x : Rat) : Rat :=
  p.foldl (fun acc (e, c) => acc + c * x ^ e) 0

def ratToFloat (r : Rat) : Float := Float.ofInt r.num / r.den.toFloat

def Poly.evalFloat (p : Poly) (x : Float) : Float :=
  p.foldl (fun acc (e, c) => acc + ratToFloat c * x ^ e.toFloat) 0.0

-- Power rule, applied n times
def Poly.deriv (p : Poly) : (n : Nat := 1) → Poly
  | 0 => p
  | n + 1 =>
    let d := p.filterMap fun (e, c) =>
      if e = 0 then none else some (e - 1, (e : Rat) * c)
    Poly.deriv d n

-- Reverse power rule, applied n times
def Poly.integ (p : Poly) : (n : Nat := 1) → Poly
  | 0 => p
  | n + 1 =>
    let i := p.map fun (e, c) => (e + 1, c / ((e + 1 : Nat) : Rat))
    Poly.integ i n

inductive Bound where
  | num (r : Rat)
  | pi
  | e

instance : OfNat Bound n := ⟨.num n⟩

def Bound.toFloat : Bound → Float
  | .num r => ratToFloat r
  | .pi => 3.141592653589793
  | .e => Float.exp 1.0

instance : ToString Bound where
  toString
    | .num r => toString r
    | .pi => "π"
    | .e => "e"

def Poly.definite (p : Poly) (a b : Bound) : Float :=
  let f := p.integ
  f.evalFloat b.toFloat - f.evalFloat a.toFloat

def Poly.isCriticalPoint (p : Poly) (x : Rat) : Bool :=
  p.deriv.eval x = 0

def Poly.toString (p : Poly) (v : String := "x") : String :=
  if p.isEmpty then "0"
  else " + ".intercalate (p.map fun (e, c) =>
    s!"{c}{if e > 0 then v else ""}{if e > 1 then s!"^{e}" else ""}")

def integralToString (p : Poly)
    (bounds : Option (Bound × Bound) := none) (v : String := "x") :
    String :=
  let range := match bounds with
    | some (a, b) => s!"[{a},{b}]"
    | none => ""
  s!"∫{range}({p.toString v}) d{v}"

def fixed (x : Float) (d : Nat := 4) : String :=
  let n := (x.abs * (10 ^ d).toFloat).round.toUInt64.toNat
  let frac := toString (n % 10 ^ d)
  let pad := "".pushn '0' (d - frac.length)
  s!"{if x < 0 then "-" else ""}{n / 10 ^ d}.{pad}{frac}"

def p : Poly := poly [3, -1, 5]   -- 3x^2 - x + 5
def q : Poly := poly [1, 2]       -- x + 2

-- Checked when the file compiles
example : p.eval 2 = 15 := by native_decide
example : p.deriv = poly [6, -1] := by native_decide
example : p.integ.deriv = p := by native_decide
example : p.isCriticalPoint (1 / 6) = true := by native_decide

def main : IO Unit := do
  let s (p : Poly) := p.toString
  IO.println s!"p          : {s p}"
  IO.println s!"p + q      : {s (p.add q)}"
  IO.println s!"p - q      : {s (p.sub q)}"
  IO.println s!"2p         : {s (p.scale 2)}"
  IO.println s!"degree, p(2): {p.degree.getD 0}, {p.eval 2}"
  IO.println
    s!"p', p'', p''': {s p.deriv} | {s (p.deriv 2)} | {s (p.deriv 3)}"
  IO.println s!"∫p, ∫∫p    : {s p.integ} | {s (p.integ 2)}"
  let i01 := integralToString p (some (0, 1))
  let i0pi := integralToString p (some (0, .pi))
  IO.println s!"{i01} = {fixed (p.definite 0 1)}"
  IO.println s!"{i0pi} = {fixed (p.definite 0 .pi)}"
  IO.println (s!"x=1/6 critical? {p.isCriticalPoint (1 / 6)}" ++
    s!"  x=0? {p.isCriticalPoint 0}")
