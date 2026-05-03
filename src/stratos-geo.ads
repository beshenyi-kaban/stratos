with Stratos.Types; use Stratos.Types;

package Stratos.Geo is

   type LLA is record
      Lat : Latitude_Deg;
      Lon : Longitude_Deg;
      Alt : Altitude_Ft;
   end record;

   type ECEF is record
      X, Y, Z : Float;     --  metres, geocentric
   end record;

   --  Great-circle distance between two surface points, metres.
   --  Altitude is ignored.
   function Great_Circle_M (A, B : LLA) return Float;

   --  Initial bearing from A to B, degrees true (0 = north, 90 = east).
   function Initial_Bearing (A, B : LLA) return Heading_Deg;

   --  Convert WGS-84 lat/lon/alt to Earth-centred Earth-fixed metres.
   function To_ECEF (P : LLA) return ECEF;

   --  Cartesian distance between two ECEF points, metres.
   function ECEF_Distance (P, Q : ECEF) return Float;

   --  Normalise a heading to [0, 360).
   function Normalise_Heading (H : Float) return Heading_Deg;

end Stratos.Geo;
