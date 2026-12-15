import Std
namespace ScreenshotPaging
-- Static snapshot only, with validated offsets and limits and exact addition.
def next (total offset limit : Nat) : Option Nat :=
  if offset + limit < total then some (offset + limit) else none

theorem nextAdvancesInside (total offset limit n : Nat)
    (hpos : 0 < limit) (h : next total offset limit = some n) :
    offset < n ∧ n < total := by
  unfold next at h
  split at h
  next hin =>
    have he : offset + limit = n := Option.some.inj h
    omega
  next _ => contradiction

theorem oversizedAdditionCannotYieldNext (total offset limit cap : Nat)
    (htotal : total ≤ cap) (hadd : cap < offset + limit) :
    next total offset limit = none := by
  unfold next
  have hn : ¬ offset + limit < total := by omega
  simp [hn]

theorem exactEndHasNoNext (offset limit : Nat) :
    next (offset + limit) offset limit = none := by simp [next]
end ScreenshotPaging
