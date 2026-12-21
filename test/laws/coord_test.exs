defmodule Tamale.CoordProofsTest do
  use ExUnit.Case, async: false
  use Lynx.Case

  alias Tamale.Coord

  def normalized_cast(num, den) do
    {:ok, {normalized_num, normalized_den}} = Coord.cast({num, den})

    normalized_den > 0 and Integer.gcd(normalized_num, normalized_den) === 1 and
      normalized_num * den === num * normalized_den
  end

  laws "Coord construction" do
    cutoff(&ArgumentError.exception/1)
    termination_suffix(&Integer.gcd_positive/2, ~LEAN"partial_fixpoint")
    termination_suffix(&Coord.new/2, ~LEAN"partial_fixpoint")

    law(cast_integer(num),
      requires: is_integer(num),
      ensures: Coord.cast(num) === {:ok, {num, 1}},
      proof: ~LEAN"""
      cases num <;> simp [«cast_integer:requires/1»] at requires
      simp [«cast_integer:ensures/1», Elixir.Tamale.Coord.«cast/1», Erlang.erlang.«=:=/2»]
      """
    )

    law(cast_zero_denominator(num),
      requires: is_integer(num),
      ensures: Coord.cast({num, 0}) === {:error, {:invalid_coordinate, {num, 0}}},
      proof: ~LEAN"""
      cases num <;> simp [«cast_zero_denominator:requires/1»] at requires
      simp [«cast_zero_denominator:ensures/1», Elixir.Tamale.Coord.«cast/1», Erlang.erlang.«=:=/2»]
      """
    )

    law(cast_nonzero_normalizes(num, den),
      requires: is_integer(num) and is_integer(den) and den !== 0,
      ensures: normalized_cast(num, den),
      proof: ~LEAN"""
      have gcd_positive_model (a b : Nat) :
          Elixir.Integer.«gcd_positive/2» (.integer a) (.integer b) =
            .ok (.integer (Nat.gcd a b)) := by
        induction b using Nat.strongRecOn generalizing a with
        | ind b ih =>
          by_cases aZero : a = 0
          · subst a
            rw [Elixir.Integer.«gcd_positive/2».eq_def]
            simp
          · by_cases bZero : b = 0
            · subst b
              rw [Elixir.Integer.«gcd_positive/2».eq_def]
              simp [aZero]
            · have recurse := ih (a % b) (Nat.mod_lt a (by omega)) b
              rw [Elixir.Integer.«gcd_positive/2».eq_def]
              simp [aZero, bZero, Erlang.erlang.«rem/2», ← Int.ofNat_tmod,
                Nat.gcd_rec b a, Nat.gcd_comm]
              simpa only [Int.natCast_emod] using recurse
      have gcd_model (a b : Int) :
          Elixir.Integer.«gcd/2» (.integer a) (.integer b) =
            .ok (.integer (Int.gcd a b)) := by
        simp [Elixir.Integer.«gcd/2», Erlang.erlang.«abs/1»,
          gcd_positive_model, Int.gcd_eq_natAbs_gcd_natAbs]
      have reduce_model (a b : Int) (nonzero : b ≠ 0) :
          Elixir.Tamale.Coord.«reduce/2» (.integer a) (.integer b) =
            .ok (.tuple #[.integer (a / (Int.gcd a b : Int)),
              .integer (b / (Int.gcd a b : Int))]) := by
        have positive : 0 < Int.gcd a b := by
          rw [Int.gcd_eq_natAbs_gcd_natAbs]
          exact Nat.gcd_pos_of_pos_right _ (Int.natAbs_pos.mpr nonzero)
        have gcd_nonzero : (Int.gcd a b : Int) ≠ 0 := by
          exact_mod_cast Nat.ne_of_gt positive
        simp [Elixir.Tamale.Coord.«reduce/2», gcd_model]
        rw [Erlang.erlang.«div/2_integers» _ _ gcd_nonzero,
          Erlang.erlang.«div/2_integers» _ _ gcd_nonzero,
          Int.tdiv_eq_ediv_of_dvd (Int.gcd_dvd_left a b),
          Int.tdiv_eq_ediv_of_dvd (Int.gcd_dvd_right a b)]
        rfl
      have new_positive (a b : Int) (positive : 0 < b) :
          Elixir.Tamale.Coord.«new/2» (.integer a) (.integer b) =
            .ok (.tuple #[.integer (a / (Int.gcd a b : Int)),
              .integer (b / (Int.gcd a b : Int))]) := by
        rw [Elixir.Tamale.Coord.«new/2».eq_def]
        simp [show b ≠ 0 by omega, show ¬b < 0 by omega, reduce_model a b (by omega)]
      cases num <;> simp [«cast_nonzero_normalizes:requires/2»] at requires
      rename_i num
      cases den <;> simp at requires
      rename_i den
      have positive_contract (a b : Int) (positive : 0 < b) :
          «normalized_cast/2» (.integer a) (.integer b) = .ok Lynx.Term.true := by
        have returned :
            Elixir.Tamale.Coord.«cast/1» (.tuple #[.integer a, .integer b]) =
              .ok (.tuple #[.atom "ok", .tuple #[.integer (a / (Int.gcd a b : Int)),
                .integer (b / (Int.gcd a b : Int))]]) := by
          simp [Elixir.Tamale.Coord.«cast/1», Erlang.erlang.«==/2», show b ≠ 0 by omega,
            new_positive a b positive]
        have gcd_positive : 0 < Int.gcd a b := by
          rw [Int.gcd_eq_natAbs_gcd_natAbs]
          exact Nat.gcd_pos_of_pos_right _ (Int.natAbs_pos.mpr (by omega))
        have quotient_nonnegative : 0 ≤ b / (Int.gcd a b : Int) := by
          apply Int.ediv_nonneg (by omega)
          exact_mod_cast Nat.zero_le _
        have quotient_nonzero : b / (Int.gcd a b : Int) ≠ 0 := by
          intro zero
          have cancelled := Int.ediv_mul_cancel (Int.gcd_dvd_right a b)
          rw [zero] at cancelled
          simp at cancelled
          omega
        have quotient_positive : 0 < b / (Int.gcd a b : Int) := by
          omega
        have a_abs : (a / (Int.gcd a b : Int)).natAbs = a.natAbs / Int.gcd a b := by
          rw [Int.natAbs_ediv]
          simp [Int.gcd_dvd_left]
        have b_abs : (b / (Int.gcd a b : Int)).natAbs = b.natAbs / Int.gcd a b := by
          rw [Int.natAbs_ediv]
          simp [Int.gcd_dvd_right]
        have normalized_gcd : Int.gcd (a / (Int.gcd a b : Int))
            (b / (Int.gcd a b : Int)) = 1 := by
          rw [Int.gcd_eq_natAbs_gcd_natAbs, a_abs, b_abs]
          exact Nat.coprime_div_gcd_div_gcd (by
            simpa [Int.gcd_eq_natAbs_gcd_natAbs] using gcd_positive)
        have cross : a / (Int.gcd a b : Int) * b = a * (b / (Int.gcd a b : Int)) := by
          have a_cancelled := Int.ediv_mul_cancel (Int.gcd_dvd_left a b)
          have b_cancelled := Int.ediv_mul_cancel (Int.gcd_dvd_right a b)
          calc
            a / (Int.gcd a b : Int) * b =
                a / (Int.gcd a b : Int) *
                  (b / (Int.gcd a b : Int) * (Int.gcd a b : Int)) := by
              rw [b_cancelled]
            _ = (a / (Int.gcd a b : Int) * (Int.gcd a b : Int)) *
                  (b / (Int.gcd a b : Int)) := by ac_rfl
            _ = a * (b / (Int.gcd a b : Int)) := by rw [a_cancelled]
        simp [«normalized_cast/2», returned, gcd_model, normalized_gcd,
          quotient_positive, cross, Erlang.erlang.«>/2»,
          Erlang.erlang.«=:=/2», Int.compare_eq_gt]
      by_cases positive : 0 < den
      · simpa [«cast_nonzero_normalizes:ensures/2»] using positive_contract num den positive
      · have negative : den < 0 := by omega
        have cast_negative :
            Elixir.Tamale.Coord.«cast/1» (.tuple #[.integer num, .integer den]) =
              Elixir.Tamale.Coord.«cast/1» (.tuple #[.integer (-num), .integer (-den)]) := by
          simp [Elixir.Tamale.Coord.«cast/1», Erlang.erlang.«==/2», requires]
          rw [Elixir.Tamale.Coord.«new/2».eq_def]
          split
          · simp [requires] at *
          · simp [Erlang.erlang.«</2», negative, Int.compare_eq_lt]
        have returned :
            Elixir.Tamale.Coord.«cast/1» (.tuple #[.integer num, .integer den]) =
              .ok (.tuple #[.atom "ok", .tuple #[.integer ((-num) / (Int.gcd (-num) (-den) : Int)),
                .integer ((-den) / (Int.gcd (-num) (-den) : Int))]]) := by
          rw [cast_negative]
          simp [Elixir.Tamale.Coord.«cast/1», Erlang.erlang.«==/2», requires,
            new_positive (-num) (-den) (by omega)]
        have gcd_positive : 0 < Int.gcd (-num) (-den) := by
          rw [Int.gcd_eq_natAbs_gcd_natAbs]
          exact Nat.gcd_pos_of_pos_right _ (Int.natAbs_pos.mpr (by omega))
        have quotient_nonnegative : 0 ≤ (-den) / (Int.gcd (-num) (-den) : Int) := by
          apply Int.ediv_nonneg (by omega)
          exact_mod_cast Nat.zero_le _
        have quotient_nonzero : (-den) / (Int.gcd (-num) (-den) : Int) ≠ 0 := by
          intro zero
          have cancelled := Int.ediv_mul_cancel (Int.gcd_dvd_right (-num) (-den))
          rw [zero] at cancelled
          simp at cancelled
          omega
        have quotient_positive : 0 < (-den) / (Int.gcd (-num) (-den) : Int) := by
          omega
        have num_abs : ((-num) / (Int.gcd (-num) (-den) : Int)).natAbs =
            (-num).natAbs / Int.gcd (-num) (-den) := by
          rw [Int.natAbs_ediv]
          simp [Int.gcd_dvd_left]
        have den_abs : ((-den) / (Int.gcd (-num) (-den) : Int)).natAbs =
            (-den).natAbs / Int.gcd (-num) (-den) := by
          rw [Int.natAbs_ediv]
          simp [Int.gcd_dvd_right]
        have normalized_gcd : Int.gcd ((-num) / (Int.gcd (-num) (-den) : Int))
            ((-den) / (Int.gcd (-num) (-den) : Int)) = 1 := by
          rw [Int.gcd_eq_natAbs_gcd_natAbs, num_abs, den_abs]
          exact Nat.coprime_div_gcd_div_gcd (by
            simpa [Int.gcd_eq_natAbs_gcd_natAbs] using gcd_positive)
        have negative_cross : (-num) / (Int.gcd (-num) (-den) : Int) * (-den) =
            (-num) * ((-den) / (Int.gcd (-num) (-den) : Int)) := by
          have num_cancelled := Int.ediv_mul_cancel (Int.gcd_dvd_left (-num) (-den))
          have den_cancelled := Int.ediv_mul_cancel (Int.gcd_dvd_right (-num) (-den))
          calc
            (-num) / (Int.gcd (-num) (-den) : Int) * (-den) =
                (-num) / (Int.gcd (-num) (-den) : Int) *
                  ((-den) / (Int.gcd (-num) (-den) : Int) * (Int.gcd (-num) (-den) : Int)) := by
              rw [den_cancelled]
            _ = ((-num) / (Int.gcd (-num) (-den) : Int) * (Int.gcd (-num) (-den) : Int)) *
                  ((-den) / (Int.gcd (-num) (-den) : Int)) := by ac_rfl
            _ = (-num) * ((-den) / (Int.gcd (-num) (-den) : Int)) := by rw [num_cancelled]
        have cross : (-num) / (Int.gcd (-num) (-den) : Int) * den =
            num * ((-den) / (Int.gcd (-num) (-den) : Int)) := by
          simpa [Int.mul_neg, Int.neg_mul] using negative_cross
        simp only [Int.neg_gcd, Int.gcd_neg] at returned normalized_gcd quotient_positive cross
        simp [«cast_nonzero_normalizes:ensures/2», «normalized_cast/2», returned,
          gcd_model, normalized_gcd, quotient_positive, cross, Erlang.erlang.«>/2»,
          Erlang.erlang.«=:=/2», Int.compare_eq_gt]
      """
    )
  end
end
