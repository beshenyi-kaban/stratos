with Ada.Text_IO; use Ada.Text_IO;
with Stratos.Geo; use Stratos.Geo;

procedure Test_Geo is

   --  London Heathrow (EGLL) and Paris CDG (LFPG).
   EGLL : constant LLA := (Lat => 51.4775, Lon => -0.4614, Alt => 0.0);
   LFPG : constant LLA := (Lat => 49.0097, Lon =>  2.5479, Alt => 0.0);

   D : Float;
   B : Float;
begin
   D := Great_Circle_M (EGLL, LFPG);
   Put_Line ("EGLL->LFPG distance (m): " & D'Image);
   --  Expected ~344 km.

   B := Float (Initial_Bearing (EGLL, LFPG));
   Put_Line ("EGLL->LFPG bearing (deg): " & B'Image);
   --  Expected ~122 deg.

   --  Heading wrap.
   Put_Line ("Normalise(-10):  " & Float (Normalise_Heading (-10.0))'Image);
   Put_Line ("Normalise(370):  " & Float (Normalise_Heading (370.0))'Image);
   Put_Line ("Normalise(360):  " & Float (Normalise_Heading (360.0))'Image);
end Test_Geo;
