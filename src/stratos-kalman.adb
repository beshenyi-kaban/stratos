with Ada.Calendar; use Ada.Calendar;
with Ada.Numerics.Elementary_Functions;
use  Ada.Numerics.Elementary_Functions;
with Stratos.Geo;
with Stratos.Config;

package body Stratos.Kalman is

   --  Project a lat/lon onto the local tangent plane anchored at the
   --  filter origin. Small-angle approximation; valid out to ~100 NM.
   procedure Project
     (F : Filter_Type;
      P : Stratos.Tracks.Plot;
      X, Y, Z : out Float)
   is
      DLat : constant Float := Float (P.Position.Lat - F.Origin_Lat);
      DLon : constant Float := Float (P.Position.Lon - F.Origin_Lon);
      Mean_Lat_R : constant Float :=
        Float (F.Origin_Lat) * Deg_To_Rad;
   begin
      Y := DLat * Deg_To_Rad * Earth_R_M;
      X := DLon * Deg_To_Rad * Earth_R_M * Cos (Mean_Lat_R);
      Z := Float (P.Position.Alt - F.Origin_Alt) * Ft_To_M;
   end Project;

   ------------------------------------------------------------------

   procedure Initialise
     (F : in out Filter_Type;
      P : Stratos.Tracks.Plot)
   is
   begin
      F.Origin_Lat := P.Position.Lat;
      F.Origin_Lon := P.Position.Lon;
      F.Origin_Alt := P.Position.Alt;
      F.X := 0.0; F.Y := 0.0; F.Z := 0.0;
      --  Initial velocity from reported ground speed and track angle.
      declare
         V    : constant Float := Float (P.Ground_Speed) * Kt_To_Mps;
         Th_R : constant Float := Float (P.Track_Angle) * Deg_To_Rad;
      begin
         --  Track angle is measured clockwise from north; convert to
         --  ENU-axis components (x = east, y = north).
         F.Vx := V * Sin (Th_R);
         F.Vy := V * Cos (Th_R);
         F.Vz := Float (P.Vertical_Rate) * Ft_To_M / 60.0;
      end;
      F.Last_T := P.Time;
      F.Q_Accel := Stratos.Config.Kalman_Q_Accel;
      F.Initialised := True;
   end Initialise;

   ------------------------------------------------------------------

   procedure Predict_Axis
     (Pos, Vel : in out Float;
      Cov      : in out Axis_Cov;
      Dt, Q    : Float)
   is
      Q_Pos : constant Float := 0.25 * Q * Q * Dt ** 4;
      Q_Vel : constant Float := Q * Q * Dt ** 2;
      Q_Cov : constant Float := 0.5 * Q * Q * Dt ** 3;
   begin
      --  State transition: x' = x + v*dt; v' = v.
      Pos := Pos + Vel * Dt;
      --  Covariance: P' = F P F^T + Q.
      Cov.Pp := Cov.Pp + 2.0 * Cov.Pc * Dt + Cov.Pv * Dt * Dt + Q_Pos;
      Cov.Pc := Cov.Pc + Cov.Pv * Dt + Q_Cov;
      Cov.Pv := Cov.Pv + Q_Vel;
   end Predict_Axis;

   --  R is supplied as a scalar; this trivial accessor lets us refer to
   --  the measurement-noise term symmetrically with the process noise.
   function Q_Of_Filter (R : Float) return Float is (R);

   procedure Update_Axis
     (Pos, Vel : in out Float;
      Cov      : in out Axis_Cov;
      Z, R     : Float)
   is
      --  Innovation covariance S = H P H^T + R, with H = [1 0].
      S : constant Float := Cov.Pp + Q_Of_Filter (R);
      Kp : constant Float := Cov.Pp / S;
      Kv : constant Float := Cov.Pc / S;
      Y  : constant Float := Z - Pos;
   begin
      Pos := Pos + Kp * Y;
      Vel := Vel + Kv * Y;
      --  Joseph-form covariance update would be more numerically stable
      --  but the standard form is adequate at the precisions here.
      Cov.Pp := (1.0 - Kp) * Cov.Pp;
      Cov.Pc := (1.0 - Kp) * Cov.Pc;
      Cov.Pv := Cov.Pv - Kv * Cov.Pc;
   end Update_Axis;

   ------------------------------------------------------------------

   procedure Step
     (F : in out Filter_Type;
      P : Stratos.Tracks.Plot)
   is
      Dt : Float := Float (P.Time - F.Last_T);
      Mx, My, Mz : Float;
   begin
      if not F.Initialised then
         Initialise (F, P);
         return;
      end if;

      if Dt <= 0.0 then
         --  Out-of-order plot. Skip.
         return;
      end if;

      Project (F, P, Mx, My, Mz);

      --  Predict.
      declare
         Q : constant Float := F.Q_Accel;
      begin
         Predict_Axis (F.X, F.Vx, F.Cx, Dt, Q);
         Predict_Axis (F.Y, F.Vy, F.Cy, Dt, Q);
         Predict_Axis (F.Z, F.Vz, F.Cz, Dt, Q);
      end;

      --  Update.
      Update_Axis (F.X, F.Vx, F.Cx, Mx, F.R_Pos);
      Update_Axis (F.Y, F.Vy, F.Cy, My, F.R_Pos);
      --  Vertical channel has noisier altimetry; tripled R.
      Update_Axis (F.Z, F.Vz, F.Cz, Mz, F.R_Pos * 3.0);

      F.Last_T := P.Time;
   end Step;

   ------------------------------------------------------------------

   procedure Read_State
     (F : Filter_Type;
      X, Y, Z, Vx, Vy, Vz : out Float)
   is
   begin
      X := F.X; Y := F.Y; Z := F.Z;
      Vx := F.Vx; Vy := F.Vy; Vz := F.Vz;
   end Read_State;

end Stratos.Kalman;
