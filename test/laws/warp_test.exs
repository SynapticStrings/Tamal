defmodule Tamale.WarpProofsTest do
  use ExUnit.Case, async: false
  use Lynx.Case

  alias Tamale.{Coord, Warp}

  laws "Warp identity" do
    cutoff(&ArgumentError.exception/1)
    cutoff(&Enum.reduce/3)
    cutoff(&Enum.map/2)
    cutoff(&Warp.eval/2)
    cutoff(&Warp.eval_piece/2)
    cutoff(&Warp.gaps/3)
    cutoff(&Warp.sort_pieces/1)
    cutoff_impls(Enumerable, except: [List])
    termination_suffix(&Integer.gcd_positive/2, ~LEAN"partial_fixpoint")
    termination_suffix(&Coord.new/2, ~LEAN"partial_fixpoint")

    law(at_identity(coord),
      requires: is_integer(coord),
      ensures: Warp.at(Warp.identity(), coord) === {:ok, {coord, 1}},
      proof: ~LEAN"""
      cases coord <;> simp [«at_identity:requires/1»] at requires
      simp [«at_identity:ensures/1», Elixir.Tamale.Warp.«at/2»,
        Elixir.Tamale.Warp.«identity/0», Elixir.Tamale.Warp.«do_at/2»,
        Elixir.Tamale.Coord.«cast/1», Lynx.Term.getMapKeys, Erlang.erlang.«=:=/2»]
      """
    )

    law(map_interval_identity(from, to),
      requires: is_integer(from) and is_integer(to) and from <= to,
      ensures: Warp.map_interval(Warp.identity(), from, to) === {:ok, {{from, 1}, {to, 1}}},
      proof: ~LEAN"""
      cases «from» <;> simp [«map_interval_identity:requires/2»] at requires
      rename_i start
      cases «to» <;> simp at requires
      rename_i stop
      by_cases less : start < stop
      · simp_all [«map_interval_identity:ensures/2», Elixir.Tamale.Warp.«map_interval/3»,
          Elixir.Tamale.Warp.«check_order/2», Elixir.Tamale.Warp.«do_map_interval/2»,
          Elixir.Tamale.Warp.«identity/0», Elixir.Tamale.Coord.«cast/1»,
          Elixir.Tamale.Coord.«gt?/2», Elixir.Tamale.Coord.«compare/2»,
          Lynx.Term.getMapKeys, Erlang.erlang.«=:=/2», Erlang.erlang.«==/2»]
      · have equal : start = stop := by omega
        subst stop
        simp [«map_interval_identity:ensures/2», Elixir.Tamale.Warp.«map_interval/3»,
          Elixir.Tamale.Warp.«check_order/2», Elixir.Tamale.Warp.«do_map_interval/2»,
          Elixir.Tamale.Warp.«identity/0», Elixir.Tamale.Coord.«cast/1»,
          Elixir.Tamale.Coord.«gt?/2», Elixir.Tamale.Coord.«compare/2»,
          Lynx.Term.getMapKeys, Erlang.erlang.«=:=/2», Erlang.erlang.«==/2», less]
      """
    )

    law(compose_identity_left(warp),
      ensures: Warp.compose(Warp.identity(), warp) === warp,
      proof: ~LEAN"""
      simp [Lynx.Term.getMapKeys, «compose_identity_left:ensures/1»,
        Elixir.Tamale.Warp.«compose/2», Elixir.Tamale.Warp.«identity/0»,
        Erlang.erlang.«=:=/2»]
      """
    )

    law(compose_identity_right(pieces),
      ensures: Warp.compose(%Warp{pieces: pieces}, Warp.identity()) === %Warp{pieces: pieces},
      proof: ~LEAN"""
      by_cases identity : pieces = Lynx.Term.atom "identity"
      · subst pieces
        simp [«compose_identity_right:ensures/1», Elixir.Tamale.Warp.«compose/2»,
          Elixir.Tamale.Warp.«identity/0», Lynx.Term.getMapKeys, Erlang.erlang.«=:=/2»]
      · simp [«compose_identity_right:ensures/1», Elixir.Tamale.Warp.«compose/2»,
          Elixir.Tamale.Warp.«identity/0», Lynx.Term.getMapKeys, Erlang.erlang.«=:=/2»,
          identity]
      """
    )

    law(invert_identity(warp),
      requires: warp === Warp.identity(),
      ensures: Warp.invert(warp) === Warp.identity(),
      proof: ~LEAN"""
      simp [«invert_identity:requires/1», Elixir.Tamale.Warp.«identity/0»,
        Erlang.erlang.«=:=/2»] at requires
      have canonical_identity : Lynx.Term.Canonical
          (Lynx.Term.map [(Lynx.Term.atom "__struct__", Lynx.Term.atom "Elixir.Tamale.Warp"),
            (Lynx.Term.atom "pieces", Lynx.Term.atom "identity")]) := by
        apply Lynx.Term.Canonical.map
        · decide
        · intro k v member
          simp at member
          rcases member with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;> exact Lynx.Term.Canonical.atom _
        · intro k v member
          simp at member
          rcases member with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;> exact Lynx.Term.Canonical.atom _
      have equality := Lynx.Term.eq_of_canonical canonical_warp canonical_identity requires
      subst warp
      simp [Lynx.Term.getMapKeys,
        «invert_identity:ensures/1», Elixir.Tamale.Warp.«invert/1»,
        Elixir.Tamale.Warp.«identity/0», Erlang.erlang.«=:=/2»]
      """
    )
  end
end
