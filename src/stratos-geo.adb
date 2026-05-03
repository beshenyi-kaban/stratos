with Ada.Numerics.Elementary_Functions;
use  Ada.Numerics.Elementary_Functions;

package body Stratos.Geo is

   --  WGS-84 ellipsoid parameters.
   A_WGS  : constant := 6_378_137.0;        --  semi-major axis, m
   F_WGS  : constant := 1.0 / 298.257223563;
   E2_WGS : constant := F_WGS * (2.0 - F_WGS);   --  first eccentricity squared

   ------------------------------------------------------------------
   --  Great_Circle_M
   --
   --  Haversine formula. Returns distance in metres along the great
   --  circle between two surface points using the mean Earth radius.
   ------------------------------------------------------------------
   function Great_Circle_M (A, B : LLA) return Float is
      Phi1   : constant Float := A.Lat * Deg_To_Rad;
      Phi2   : constant Float := B.Lat * Deg_To_Rad;
      DPhi   : constant Float := (B.Lat - A.Lat) * Deg_To_Rad;
      DLam   : constant Float := (B.Lon - A.Lon) * Deg_To_Rad;
      H      : Float;
   begin
      H := Sin (DPhi / 2.0) ** 2
         + Cos (Phi1) * Cos (Phi2) * Sin (DLam / 2.0) ** 2;
      --  2 * R * asin(sqrt(h)) is numerically equivalent to atan2 form
      --  for small h and is cheaper.
      return 2.0 * Earth_R_M * Arcsin (Sqrt (H));
   end Great_Circle_M;

   ------------------------------------------------------------------
   --  Initial_Bearing
   ------------------------------------------------------------------
   function Initial_Bearing (A, B : LLA) return Heading_Deg is
      Phi1 : constant Float := A.Lat * Deg_To_Rad;
      Phi2 : constant Float := B.Lat * Deg_To_Rad;
      DLam : constant Float := (B.Lon - A.Lon) * Deg_To_Rad;
      Y    : constant Float := Sin (DLam) * Cos (Phi2);
      X    : constant Float := Cos (Phi1) * Sin (Phi2)
                             - Sin (Phi1) * Cos (Phi2) * Cos (DLam);
      Theta : Float;
   begin
      Theta := Arctan (Y, X) * Rad_To_Deg;
      return Normalise_Heading (Theta);
   end Initial_Bearing;

   ------------------------------------------------------------------
   --  To_ECEF
   ------------------------------------------------------------------
   function To_ECEF (P : LLA) return ECEF is
      Phi    : constant Float := P.Lat * Deg_To_Rad;
      Lam    : constant Float := P.Lon * Deg_To_Rad;
      H      : constant Float := P.Alt * Ft_To_M;
      Sin_Phi : constant Float := Sin (Phi);
      Cos_Phi : constant Float := Cos (Phi);
      N      : constant Float := A_WGS / Sqrt (1.0 - E2_WGS * Sin_Phi * Sin_Phi);
      Result : ECEF;
   begin
      Result.X := (N + H) * Cos_Phi * Cos (Lam);
      Result.Y := (N + H) * Cos_Phi * Sin (Lam);
      --  Polar component: (N(1 - e^2) + h) sin(phi)
      Result.Z := (N * (1.0 - E2_WGS) + H) * Sin_Phi;
      return Result;
   end To_ECEF;

   ------------------------------------------------------------------
   --  ECEF_Distance
   ------------------------------------------------------------------
   function ECEF_Distance (P, Q : ECEF) return Float is
      DX : constant Float := P.X - Q.X;
      DY : constant Float := P.Y - Q.Y;
      DZ : constant Float := P.Z - Q.Z;
   begin
      return Sqrt (DX * DX + DY * DY + DZ * DZ);
   end ECEF_Distance;

   ------------------------------------------------------------------
   --  Normalise_Heading
   ------------------------------------------------------------------
   function Normalise_Heading (H : Float) return Heading_Deg is
      R : Float := Float'Remainder (H, 360.0);
   begin
      if R = 360.0 then
         R := 0.0;
      end if;
      return Heading_Deg (R);
   end Normalise_Heading;

end Stratos.Geo;
