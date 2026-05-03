with Ada.Calendar; use Ada.Calendar;
with Ada.Text_IO;
with Stratos.Config;
with Stratos.Logging;
with Stratos.Tracks;
with Stratos.Conflict;
with Stratos.Alerts;
with Stratos.Geo;

--  End-to-end demo: feed a handful of synthetic plots, run conflict
--  evaluation, and print resulting alerts.
procedure Run_Pipeline is

   procedure On_Alert (A : Stratos.Alerts.Alert) is
   begin
      Ada.Text_IO.Put_Line
        ("ALERT severity=" & Stratos.Conflict.Severity'Image (A.Severity)
         & " msg=" & A.Message (A.Message'First .. A.Message'First + A.Msg_Len - 1));
   end On_Alert;

   T0 : constant Time := Clock;
   Id : Stratos.Tracks.Track_Id;

   procedure Push
     (Lat, Lon : Float; Alt : Float; GS : Float; TR : Float; Tag : Natural)
   is
      P : Stratos.Tracks.Plot;
   begin
      P.Time         := T0 + Duration (Tag);
      P.Position     := (Lat, Lon, Alt);
      P.Ground_Speed := GS;
      P.Track_Angle  := TR;
      P.Vertical_Rate := 0.0;
      P.Address      := 16#ABC000# + Stratos.Types.ICAO_Address (Tag);
      P.Has_Mode_S   := True;
      Stratos.Tracks.Update (P, Id);
   end Push;

begin
   Stratos.Config.Load_File ("config/stratos.cfg");
   Stratos.Logging.Set_Threshold (Stratos.Logging.Info);
   Stratos.Alerts.Register (On_Alert'Unrestricted_Access);

   --  Two converging tracks at FL350.
   Push (51.50, -0.40, 35_000.0, 450.0,  90.0, 1);
   Push (51.50,  0.20, 35_000.0, 450.0, 270.0, 2);

   declare
      Snap : constant Stratos.Tracks.Track_Array := Stratos.Tracks.Snapshot;
      Cs   : constant Stratos.Conflict.Pair_Conflict_Array :=
        Stratos.Conflict.Evaluate (Snap);
   begin
      for C of Cs loop
         Stratos.Alerts.Submit (C);
      end loop;
   end;

   Stratos.Alerts.Sweep;
end Run_Pipeline;
