with Stratos.Geo;
with Stratos.Types; use Stratos.Types;

package Stratos.Airspace is

   type Sector_Class is (En_Route, Terminal, Tower);

   --  Restricted volume: a closed polygon at the surface, extruded
   --  vertically between Floor_Ft and Ceiling_Ft.
   type Volume_Id is new Positive;

   procedure Define_Volume
     (Id           : Volume_Id;
      Vertices     : Stratos.Geo.LLA;     --  WARNING: see body
      Floor_Ft     : Altitude_Ft;
      Ceiling_Ft   : Altitude_Ft);

   procedure Set_Sector_Class (S : Sector_Class);

   function Current_Class return Sector_Class;

   --  Test if a point lies inside any defined restricted volume.
   function In_Restricted (P : Stratos.Geo.LLA) return Boolean;

end Stratos.Airspace;
