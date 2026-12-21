defmodule Tamale.SpaceProofsTest do
  use ExUnit.Case, async: false
  use Lynx.Case

  alias Tamale.Space

  def space(ids, version, log, base_version, seen),
    do: %Space{ids: ids, version: version, log: log, base_version: base_version, seen: seen}

  laws "Space batch and log boundaries" do
    cutoff(&Space.run_ops/2)
    cutoff(&Enum.filter/2)
    cutoff_impls(Enumerable, except: [List])

    law(apply_batch_empty(ids, version, log, base_version, seen),
      ensures:
        Space.apply_batch(space(ids, version, log, base_version, seen), []) ===
          {:ok, space(ids, version, log, base_version, seen)},
      proof: ~LEAN"""
      simp [Lynx.Term.getMapKeys, «apply_batch_empty:ensures/5», «space/5», Elixir.Tamale.Space.«apply_batch/2»,
        Erlang.erlang.«=:=/2»]
      """
    )

    law(apply_op_eq_apply_batch(ids, version, log, base_version, seen, op, updated),
      requires:
        Space.apply_op(
          %Space{ids: ids, version: version, log: log, base_version: base_version, seen: seen},
          op
        ) ===
          {:ok, updated},
      ensures:
        Space.apply_op(
          %Space{ids: ids, version: version, log: log, base_version: base_version, seen: seen},
          op
        ) ===
          Space.apply_batch(
            %Space{ids: ids, version: version, log: log, base_version: base_version, seen: seen},
            [op]
          ),
      proof: ~LEAN"""
      simp only [«apply_op_eq_apply_batch:requires/7», Elixir.Tamale.Space.«apply_op/2»,
        Erlang.erlang.«=:=/2», Lynx.Except.ok_bind, Lynx.Except.pure_eq_ok] at requires
      cases result : Elixir.Tamale.Space.«apply_batch/2»
        (Lynx.Term.map [(Lynx.Term.atom "__struct__", Lynx.Term.atom "Elixir.Tamale.Space"),
          (Lynx.Term.atom "ids", ids), (Lynx.Term.atom "version", version),
          (Lynx.Term.atom "log", log), (Lynx.Term.atom "base_version", base_version),
          (Lynx.Term.atom "seen", seen)])
        (Lynx.Term.list [op])
      <;> simp only [«apply_op_eq_apply_batch:ensures/7», Elixir.Tamale.Space.«apply_op/2»,
        Erlang.erlang.«=:=/2», Lynx.Term.equalExact_eq_decide, Lynx.Term.compareExact_self,
        Lynx.Except.ok_bind, Lynx.Except.error_bind, Lynx.Except.pure_eq_ok, result,
        decide_eq_true_eq, ite_true] at requires ⊢
      all_goals cases requires
      """
    )

    law(log_from_future(ids, version, log, base_version, seen, from_version),
      requires: is_integer(version) and is_integer(from_version) and version < from_version,
      ensures:
        Space.log_from(space(ids, version, log, base_version, seen), from_version) ===
          {:error, {:future_version, from_version}},
      proof: ~LEAN"""
      cases version <;> simp [«log_from_future:requires/6»] at requires
      rename_i version
      cases «from_version» <;> simp at requires
      rename_i from_version
      simp [Lynx.Term.getMapKeys, «log_from_future:ensures/6», «space/5»,
        Elixir.Tamale.Space.«log_from/2», Erlang.erlang.«>/2», Erlang.erlang.«=:=/2»,
        Int.compare_eq_gt, requires]
      """
    )
  end

  laws "Space empty log head" do
    cutoff_impls(Enumerable, except: [List])

    law(log_from_empty_head(ids, version, seen),
      requires: is_integer(version) and 0 <= version,
      ensures: Space.log_from(space(ids, version, [], 0, seen), version) === {:ok, []},
      proof: ~LEAN"""
      cases version <;> simp [«log_from_empty_head:requires/3»] at requires
      rename_i version
      refine ⟨1, ?_⟩
      intro depth bound
      obtain ⟨depth, rfl⟩ := Nat.exists_eq_add_of_le bound
      simp [Lynx.Term.getMapKeys, Lynx.apply, «log_from_empty_head:ensures/3», «space/5»,
        Elixir.Tamale.Space.«log_from/2», Elixir.Enum.«filter/2»,
        Elixir.Enum.«filter_list/2», Erlang.erlang.«>/2», Erlang.erlang.«</2»,
        Erlang.erlang.«=:=/2», Int.compare_eq_lt, show ¬version < 0 by omega]
      """
    )
  end
end
