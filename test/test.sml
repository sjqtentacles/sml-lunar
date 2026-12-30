structure Tests =
struct
  open Harness
  fun close name e a eps = check name (Real.abs (e - a) <= eps)

  fun run () =
  let
    val () = section "illuminatedFraction"
    val () = close "illuminated new (0 deg)"  0.0 (Lunar.illuminatedFraction 0.0)   1e~12
    val () = close "illuminated full (180 deg)" 1.0 (Lunar.illuminatedFraction 180.0) 1e~12
    val () = close "illuminated quarter (90 deg)" 0.5 (Lunar.illuminatedFraction 90.0) 1e~12

    val () = section "phaseAngle"
    val () = close "phaseAngle new->full" 180.0
               (Lunar.phaseAngle {sunLonDeg=0.0, moonLonDeg=180.0}) 1e~12
    val () = close "phaseAngle wraps 350->10" 20.0
               (Lunar.phaseAngle {sunLonDeg=350.0, moonLonDeg=10.0}) 1e~12

    val () = section "phaseName"
    val () = checkString "phaseName new"          ("New",           Lunar.phaseName (0.0, true))
    val () = checkString "phaseName first quarter" ("First Quarter", Lunar.phaseName (0.5, true))
    val () = checkString "phaseName full"          ("Full",          Lunar.phaseName (1.0, true))
    val () = checkString "phaseName waxing crescent" ("Waxing Crescent", Lunar.phaseName (0.25, true))
    val () = checkString "phaseName waning gibbous"  ("Waning Gibbous",  Lunar.phaseName (0.75, false))

    val () = section "phaseName thresholds"
    val () = List.app
      (fn (label, frac, waxing, waning) =>
         (checkString ("phaseName " ^ label ^ " waxing") (waxing, Lunar.phaseName (frac, true));
          checkString ("phaseName " ^ label ^ " waning") (waning, Lunar.phaseName (frac, false))))
      [ ("0.0",  0.0,  "New",             "New")
      , ("0.02", 0.02, "Waxing Crescent", "Waning Crescent")
      , ("0.25", 0.25, "Waxing Crescent", "Waning Crescent")
      , ("0.48", 0.48, "First Quarter",   "Waning Crescent")
      , ("0.5",  0.5,  "First Quarter",   "Last Quarter")
      , ("0.52", 0.52, "Waxing Gibbous",  "Last Quarter")
      , ("0.75", 0.75, "Waxing Gibbous",  "Waning Gibbous")
      , ("0.98", 0.98, "Full",            "Full")
      , ("1.0",  1.0,  "Full",            "Full") ]

    val () = section "phaseAngle range"
    fun ang (s, m) = Lunar.phaseAngle {sunLonDeg = s, moonLonDeg = m}
    fun inRange a = a >= 0.0 andalso a < 360.0
    val () = close "phaseAngle tiny negative difference -> 0" 0.0
               (ang (10.000000000000002, 10.0)) 1e~12
    val () = close "phaseAngle difference -360 -> 0" 0.0 (ang (360.0, 0.0)) 1e~12
    val () = close "phaseAngle multi-turn negative" 350.0 (ang (730.0, 0.0)) 1e~9
    val () = check "phaseAngle 7.8e11 does not overflow" (inRange (ang (0.0, 7.8e11)))
    val () = check "phaseAngle 1e20 in range" (inRange (ang (0.0, 1e20)))
    val () = check "phaseAngle -1e20 in range" (inRange (ang (1e20, 0.0)))
    val () = check "phaseAngle smallest negative in range" (inRange (ang (1e~300, 0.0)))

    val () = section "ageDays"
    val age0 = Lunar.ageDays 2451550.1
    val () = close "ageDays at epoch ~ 0" 0.0 age0 0.01
    val age1 = Lunar.ageDays 2451560.0
    val () = check "ageDays in [0, synodicMonth)" 
               (age1 >= 0.0 andalso age1 < Lunar.synodicMonth)

    val () = section "isWaxing"
    val () = checkBool "isWaxing at epoch" (true, Lunar.isWaxing 2451550.1)

    val () = section "nextNewMoon"
    val nnm = Lunar.nextNewMoon 2451550.1
    val () = close "nextNewMoon after epoch ~ epoch + synodic" 
               (2451550.1 + Lunar.synodicMonth) nnm 0.01

    val () = section "nextFullMoon"
    val nfm = Lunar.nextFullMoon 2451550.1
    val () = close "nextFullMoon after new moon ~ 14.77 days later"
               14.765 (nfm - 2451550.1) 0.1

    val () = section "iterating next new/full moon"
    (* Each step must advance by one mean month, never return its argument. *)
    fun steps next jd0 =
      let
        fun go (0, _) = true
          | go (k, jd) =
              let val jd' = next jd
              in jd' > jd
                 andalso Real.abs (jd' - jd - Lunar.synodicMonth) <= 1e~6
                 andalso go (k - 1, jd')
              end
      in go (1000, next jd0) end
    val () = check "1000 new moons from 2440000.5" (steps Lunar.nextNewMoon 2440000.5)
    val () = check "1000 full moons from 2440000.5" (steps Lunar.nextFullMoon 2440000.5)
    val () = check "1000 new moons from before the epoch" (steps Lunar.nextNewMoon 2400000.0)
    val () = check "1000 full moons from before the epoch" (steps Lunar.nextFullMoon 2400000.0)
    val () = close "nextNewMoon of a new moon" 2440033.170347330
               (Lunar.nextNewMoon (Lunar.nextNewMoon 2440000.5)) 1e~6
    val () = check "next moons are after jd and at most one month away"
               (List.all
                  (fn i =>
                     let val jd = 2440000.0 + Real.fromInt i * 7.3
                         fun ok t = t > jd andalso t - jd <= Lunar.synodicMonth + 1e~6
                     in ok (Lunar.nextNewMoon jd) andalso ok (Lunar.nextFullMoon jd) end)
                  (List.tabulate (3000, fn i => i)))

  in Harness.run () end
end
