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

namespace StablePaging
open PagingSnapshot

-- Abstracts retained Map entry, directory equality and the monotonic expiry check.
structure Snapshot (α : Type) where
  dir : Nat
  expires : Nat
  rows : List α

def serve (stored : Option (Snapshot α)) (dir now offset limit : Nat)
    (_liveRows : List α) : Option (List α × Option Nat) :=
  stored.bind fun e =>
    if dir = e.dir ∧ now < e.expires then
      some (page e.rows offset limit, next e.rows.length offset limit)
    else none

theorem acceptedExactlyForMatchingUnexpired (e : Snapshot α)
    (dir now offset limit : Nat) (live : List α) :
    (serve (some e) dir now offset limit live).isSome = true ↔ dir = e.dir ∧ now < e.expires := by
  by_cases h : dir = e.dir ∧ now < e.expires <;> simp [serve, h]

theorem snapshotPageExact (e : Snapshot α) (now offset limit : Nat)
    (live : List α) (valid : now < e.expires) :
    serve (some e) e.dir now offset limit live =
      some (page e.rows offset limit, next e.rows.length offset limit) := by
  simp [serve, valid]

theorem actualLiveRowsIrrelevant (stored : Option (Snapshot α)) (dir now offset limit : Nat)
    (before after : List α) :
    serve stored dir now offset limit before = serve stored dir now offset limit after := rfl

theorem evictedDoesNotFallBack (dir now offset limit : Nat) (live : List α) :
    serve none dir now offset limit live = none := rfl

theorem completeValidSnapshotReturnsOriginal (e : Snapshot α) (limit : Nat)
    (positive : 0 < limit) :
    walk e.rows limit e.rows.length 0 = e.rows :=
  allPagesRecoverInput e.rows limit positive
end StablePaging
