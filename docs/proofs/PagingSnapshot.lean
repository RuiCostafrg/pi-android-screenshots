import Std
namespace PagingSnapshot
-- `slice(offset, offset + limit)` modeled as take after dropping offset.
def page (xs : List α) (offset limit : Nat) : List α :=
  (xs.drop offset).take limit

def next (total offset limit : Nat) : Option Nat :=
  if offset + limit < total then some (offset + limit) else none

def walk (xs : List α) (limit : Nat) : Nat → Nat → List α
  | 0, _ => []
  | fuel + 1, offset =>
    page xs offset limit ++
      match next xs.length offset limit with
      | none => []
      | some n => walk xs limit fuel n

theorem pageWithRemainingSuffix (xs : List α) (offset limit : Nat) :
    page xs offset limit ++ xs.drop (offset + limit) = xs.drop offset := by
  simpa [page, List.drop_drop, Nat.add_comm] using
    List.take_append_drop limit (xs.drop offset)

theorem walkReturnsOrderedSuffix (xs : List α) (limit fuel offset : Nat)
    (positive : 0 < limit) (enough : xs.length ≤ offset + fuel) :
    walk xs limit fuel offset = xs.drop offset := by
  induction fuel generalizing offset with
  | zero =>
    simp at enough
    simp [walk, List.drop_eq_nil_of_le enough]
  | succ fuel ih =>
    simp only [walk, next]
    by_cases interior : offset + limit < xs.length
    · simp only [ite_eq_left interior]
      rw [ih (offset + limit) (by omega)]
      exact pageWithRemainingSuffix xs offset limit
    · simp only [ite_eq_right interior]
      have empty : xs.drop (offset + limit) = [] :=
        List.drop_eq_nil_of_le (by omega)
      simpa [empty] using pageWithRemainingSuffix xs offset limit

theorem allPagesRecoverInput (xs : List α) (limit : Nat) (positive : 0 < limit) :
    walk xs limit xs.length 0 = xs := by
  simpa using walkReturnsOrderedSuffix xs limit xs.length 0 positive (by omega)
end PagingSnapshot
