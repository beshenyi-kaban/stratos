with Ada.Calendar;
with Stratos.Types; use Stratos.Types;
with Stratos.Geo;

package Stratos.Tracks is

   --  A surveillance "plot": a single radar return or ADS-B position
   --  report from which a track is updated.
   type Plot is record
      Time     : Time_Of_Day;
      Position : Stratos.Geo.LLA;
      Ground_Speed : Speed_Kt   := 0.0;
      Track_Angle  : Heading_Deg := 0.0;
      Vertical_Rate : VRate_Fpm := 0.0;
      Squawk       : Squawk_Code := 0;
      Address      : ICAO_Address := 0;
      Has_Mode_S   : Boolean := False;
   end record;

   --  Smoothed track state. Position and velocity in ENU metres,
   --  centred on the local airspace origin.
   type Track_State is record
      Id            : Track_Id;
      Last_Plot     : Plot;
      X, Y, Z       : Float;     --  metres, ENU
      Vx, Vy, Vz    : Float;     --  m/s, ENU
      Last_Updated  : Time_Of_Day;
      Updates       : Natural := 0;
      Squawk        : Squawk_Code := 0;
      Emergency     : Boolean := False;   --  any of 7500/7600/7700
   end record;

   type Track_Array is array (Positive range <>) of Track_State;

   --  Insert or update a track from a new plot. Returns the assigned
   --  track id. Tracks are correlated by Mode-S address when present,
   --  otherwise by nearest-neighbour within a 2 NM gate.
   procedure Update (P : Plot; Id : out Track_Id);

   --  Snapshot of all live tracks. The returned array is freshly
   --  allocated; the caller may iterate freely.
   function Snapshot return Track_Array;

   --  Drop a track explicitly (e.g. on landing).
   procedure Retire (Id : Track_Id);

   --  Age out tracks not updated within the configured timeout.
   --  Should be called periodically (~1 Hz).
   procedure Sweep (Now : Time_Of_Day);

   --  Number of currently live tracks.
   function Count return Natural;

end Stratos.Tracks;
