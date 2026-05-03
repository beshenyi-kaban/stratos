with Stratos.Tracks;
with Stratos.Types; use Stratos.Types;

package Stratos.Kalman is

   --  Constant-velocity Kalman filter, 6-state (x, y, z, vx, vy, vz).
   --  Position in metres ENU relative to a local tangent plane anchored
   --  on the first observation. Velocity in m/s.

   type Filter_Type is private;
   type Filter_Access is access all Filter_Type;

   procedure Initialise
     (F : in out Filter_Type;
      P : Stratos.Tracks.Plot);

   --  Apply prediction + measurement update from a new plot.
   procedure Step
     (F : in out Filter_Type;
      P : Stratos.Tracks.Plot);

   procedure Read_State
     (F : Filter_Type;
      X, Y, Z, Vx, Vy, Vz : out Float);

private

   --  Diagonal covariance representation. The cross-covariances between
   --  position and velocity are tracked but the off-block-diagonal terms
   --  between axes are assumed independent (xy, xz, yz = 0).
   type Axis_Cov is record
      Pp, Pv, Pc : Float;       --  pos var, vel var, pos-vel cov
   end record;

   type Filter_Type is record
      Origin_Lat : Latitude_Deg  := 0.0;
      Origin_Lon : Longitude_Deg := 0.0;
      Origin_Alt : Altitude_Ft   := 0.0;
      X, Y, Z    : Float := 0.0;
      Vx, Vy, Vz : Float := 0.0;
      Last_T     : Time_Of_Day;
      Cx, Cy, Cz : Axis_Cov := (Pp => 100.0, Pv => 25.0, Pc => 0.0);
      Q_Accel    : Float := 1.5;       --  process noise (m/s^2)
      R_Pos      : Float := 50.0;      --  measurement noise (m)
      Initialised : Boolean := False;
   end record;

end Stratos.Kalman;
