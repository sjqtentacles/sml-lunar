structure Lunar :> LUNAR =
struct
  val synodicMonth     = 29.530588853
  val anomalisticMonth = 27.554549878
  val meanDistanceKm   = 384400.0
  val newMoonEpoch     = 2451550.1  (* JD of known new moon 2000-01-06.6 *)

  fun phaseAngle {sunLonDeg, moonLonDeg} =
    let
      (* Reduce again while rounding leaves the result outside [0, 360):
         adding 360.0 to a tiny negative remainder gives exactly 360.0. *)
      fun norm d =
        let val r = d - 360.0 * Real.realFloor (d / 360.0)
            val r = if r < 0.0 then r + 360.0 else r
        in if r < 0.0 orelse r >= 360.0 then norm r else r end
    in norm (moonLonDeg - sunLonDeg) end

  fun illuminatedFraction ang =
    (1.0 - Math.cos (ang * Math.pi / 180.0)) / 2.0

  fun phaseName (frac, waxing) =
    if frac < 0.02 then "New"
    else if frac >= 0.98 then "Full"
    else if frac < 0.48 andalso waxing then "Waxing Crescent"
    else if frac < 0.52 andalso waxing then "First Quarter"
    else if waxing then "Waxing Gibbous"
    else if frac > 0.52 then "Waning Gibbous"
    else if frac > 0.48 then "Last Quarter"
    else "Waning Crescent"

  fun ageDays jd =
    let val elapsed = jd - newMoonEpoch
        val n = Real.realFloor (elapsed / synodicMonth)
        val age = elapsed - n * synodicMonth
        val age = if age < 0.0 then age + synodicMonth else age
    in if age >= synodicMonth then 0.0 else age end

  fun isWaxing jd = ageDays jd < synodicMonth / 2.0

  (* First instant epoch + (k + offset) * synodicMonth strictly after jd, for
     integer k. Computed from the lunation number, not by adding a remainder
     to jd: a remainder below one ulp of jd would return jd itself. Rounding
     can put k off by one, so at most three candidates are tried; the bound
     also ends the search for a non-finite jd. *)
  fun nextAt offset jd =
    let
      val k = Real.realFloor ((jd - newMoonEpoch) / synodicMonth)
      fun try i =
        let val t = newMoonEpoch + (k + offset + Real.fromInt i) * synodicMonth
        in if t > jd orelse i >= 2 then t else try (i + 1) end
    in try 0 end

  val nextNewMoon = nextAt 0.0

  val nextFullMoon = nextAt 0.5
end
