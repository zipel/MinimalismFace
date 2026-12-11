# Flashlight: the beams' light (2026-12-04)

The owner found Pro's Flashlight too plain (2026-12-04) and asked for a very faint, funnel-shaped streak of light
in the background, or a dial lit one mark further either side. Eight versions were compared in the fēnix 8
simulator (`images/flashlight-comparison.png`, 1 to 6 at 10:09, 7 and 8 at 12:04 with the hands together):

1. Today's: 3 minutes either side (19 degrees), no light.
2. 4 minutes either side (25 degrees), no light.
3. and 4. A cone from the centre across each beam, in three greys brighter toward the hand: faint (0x101010,
   0x181818, 0x202020) and stronger (0x181818, 0x282828, 0x383838).
5. and 6. A funnel from each hand's tip that widened to the beam at the dial, brighter toward the marks, in the same
   two sets of greys.
7. and 8. The faint cone and the faint funnel at 4 minutes, hands together.

The owner's pick: the cone at 4 minutes either side, in one grey, 0x181818 (the middle grey of 3).

## How it's drawn

- The awake face is cleared to 0x181818 instead of black. `hideOutsideBeams` already paints black sectors everywhere
  outside the beams, so the grey that's left is exactly the two cones, with no extra drawing per frame. Asleep,
  the always-on face is still drawn on black.
- Only on AMOLED screens: the screen sizes `monkey.jungle` and `pro.jungle` give the Smooth seconds setting, checked with
  `Rez.Strings has :SmoothSecondsTitle`. MIP screens have 64 colours (each channel 0x00, 0x55, 0xAA or 0xFF), so
  0x181818 would come out black there; they, and the Venu Sq's LCD, keep the black background and get only the
  wider beams.
- Not `requiresBurnInProtection`: Garmin's AMOLED FAQ in the SDK says that on watches without
  `System.getDisplayMode` (the original Venu models and the D2 Air, and the Venu Sq) it tells low power from high
  power, so read while awake it says false. A review on 2026-12-04 caught this.
- Grey only in high power: `_isAwake` is a guess until the first sleep event, so the face also asks the watch
  (`getDisplayMode` where it exists, otherwise that flag) before clearing to grey. The simulator reads the flag as
  true on the original Venu even while awake, so it shows no cone there (2026-12-04); a real Venu or D2 Air shows
  it only if the watch behaves as the FAQ says. Not checked on one. Either way it never shows grey in low power.
- Greys whose channels are multiples of 8 stay grey on 16-bit screens. In the simulator's captures 0x101010,
  0x181818 and 0x202020 came out exact, and 0x282828 as 0x292829.
- Anything drawn after the mask must not paint black inside a beam. The battery field used to fill its inside with
  black, which would have left a dark box in the cone, so Pro's battery leaves its inside undrawn: it fills the
  rounded body four times, each clipped (`setClip`) to one side of the outline. Lite is unchanged.
- The funnel and the three-grey versions weren't kept. They were drawn as extra polygons before the dial: the
  cone's three layers as sectors from the centre (6 fills a frame), the funnel as 4 bands of 14 points per hand,
  rebuilt when a hand moved (8 fills a frame).
