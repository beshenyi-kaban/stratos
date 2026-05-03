package body Stratos.Airspace is

   --  Single-volume placeholder. The polygon definition API will be
   --  generalised once the surveillance-data ingest is stable.
   type Volume_Rec is record
      Defined  : Boolean := False;
      Centre   : Stratos.Geo.LLA;
      Floor    : Altitude_Ft := 0.0;
      Ceiling  : Altitude_Ft := 60_000.0;
   end record;

   Volumes : array (1 .. 64) of Volume_Rec;
   Klass   : Sector_Class := En_Route;

   procedure Define_Volume
     (Id           : Volume_Id;
      Vertices     : Stratos.Geo.LLA;
      Floor_Ft     : Altitude_Ft;
      Ceiling_Ft   : Altitude_Ft)
   is
      I : constant Positive := Positive (Id);
   begin
      Volumes (I).Defined := True;
      Volumes (I).Centre  := Vertices;
      Volumes (I).Floor   := Floor_Ft;
      Volumes (I).Ceiling := Ceiling_Ft;
   end Define_Volume;

   procedure Set_Sector_Class (S : Sector_Class) is
   begin
      Klass := S;
   end Set_Sector_Class;

   function Current_Class return Sector_Class is (Klass);

   function In_Restricted (P : Stratos.Geo.LLA) return Boolean is
      use Stratos.Geo;
      D : Float;
   begin
      for V of Volumes loop
         if V.Defined
           and then P.Alt >= V.Floor
           and then P.Alt <= V.Ceiling
         then
            D := Great_Circle_M (P, V.Centre);
            --  Treat any volume centre within 5 NM as a hit. Polygon
            --  containment is in the next milestone.
            if D <= 5.0 * 1854.0 then
               return True;
            end if;
         end if;
      end loop;
      return False;
   end In_Restricted;

end Stratos.Airspace;
