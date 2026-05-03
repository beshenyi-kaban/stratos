with Ada.Numerics.Elementary_Functions;
use  Ada.Numerics.Elementary_Functions;
with Stratos.Config;

package body Stratos.Conflict is

   --  Foot-to-metre factor used for vertical separation comparison.
   --  Defined locally to avoid dragging Stratos.Types into call sites.
   FT_M : constant := 0.305;

   ------------------------------------------------------------------
   --  CPA
   --
   --  Linear extrapolation of two tracks at constant velocity. The
   --  closest point of approach occurs at:
   --
   --      t* = - (dr . dv) / |dv|^2
   --
   --  with dr = r2 - r1, dv = v2 - v1.
   ------------------------------------------------------------------
   procedure CPA
     (X1, Y1, Vx1, Vy1 : Float;
      X2, Y2, Vx2, Vy2 : Float;
      T_CPA, Min_Sep   : out Float)
   is
      DX  : constant Float := X2 - X1;
      DY  : constant Float := Y2 - Y1;
      DVx : constant Float := Vx2 - Vx1;
      DVy : constant Float := Vy2 - Vy1;
      V2  : constant Float := DVx * DVx + DVy * DVy;
      Dot : constant Float := DX * DVx + DY * DVy;
      T   : Float;
      Px, Py : Float;
   begin
      if V2 < 1.0e-6 then
         --  Parallel tracks at the same speed; separation is constant.
         T := 0.0;
      else
         T := Dot / V2;
         if T < 0.0 then
            --  CPA is in the past; treat current separation as the
            --  minimum we are interested in.
            T := 0.0;
         end if;
      end if;

      Px := DX + DVx * T;
      Py := DY + DVy * T;
      T_CPA   := T;
      Min_Sep := Sqrt (Px * Px + Py * Py);
   end CPA;

   ------------------------------------------------------------------

   function Vertical_Sep_Ft (A, B : Track_State) return Float is
      ZA : constant Float := A.Z / FT_M;
      ZB : constant Float := B.Z / FT_M;
   begin
      return abs (ZA - ZB);
   end Vertical_Sep_Ft;

   ------------------------------------------------------------------

   function Classify
     (T_CPA       : Float;
      Min_Sep_M   : Float;
      Vert_Sep_Ft : Float) return Severity
   is
      Lat_Min : constant Float :=
        Stratos.Config.Sep_Lateral_NM * 1852.0;
      Vert_Min : constant Float :=
        Stratos.Config.Sep_Vertical_Ft;
   begin
      --  If predicted separation respects either dimension, no conflict.
      if Min_Sep_M >= Lat_Min or else Vert_Sep_Ft >= Vert_Min then
         return Advisory;     --  Used downstream as "no alert".
      end if;
      if T_CPA <= 30.0 then
         return Warning;
      elsif T_CPA <= 60.0 then
         return Caution;
      else
         return Advisory;
      end if;
   end Classify;

   ------------------------------------------------------------------

   function Evaluate (Tracks : Track_Array) return Pair_Conflict_Array is
      Look_Ahead : constant Float := Stratos.Config.STCA_Lookahead_S;
      Tmp : Pair_Conflict_Array (1 .. Tracks'Length * Tracks'Length);
      N   : Natural := 0;
      T_CPA, Min_Sep, Vert : Float;
      Lvl : Severity;
   begin
      for I in Tracks'Range loop
         for J in I + 1 .. Tracks'Last loop
            CPA (Tracks (I).X, Tracks (I).Y,
                 Tracks (I).Vx, Tracks (I).Vy,
                 Tracks (J).X, Tracks (J).Y,
                 Tracks (J).Vx, Tracks (J).Vy,
                 T_CPA, Min_Sep);

            if T_CPA <= Look_Ahead then
               Vert := Vertical_Sep_Ft (Tracks (I), Tracks (J));
               Lvl  := Classify (T_CPA, Min_Sep, Vert);
               if Lvl /= Advisory then
                  N := N + 1;
                  Tmp (N) :=
                    (A => Tracks (I).Id,
                     B => Tracks (J).Id,
                     T_CPA_S     => T_CPA,
                     Min_Sep_M   => Min_Sep,
                     Vertical_Ft => Vert,
                     Level       => Lvl);
               end if;
            end if;
         end loop;
      end loop;
      return Tmp (1 .. N);
   end Evaluate;

end Stratos.Conflict;
