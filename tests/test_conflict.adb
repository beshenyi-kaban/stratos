with Ada.Text_IO; use Ada.Text_IO;
with Stratos.Conflict; use Stratos.Conflict;

procedure Test_Conflict is
   T_CPA, Min_Sep : Float;
begin
   --  Two aircraft on opposing tracks, head-on, 20 km apart, 250 m/s
   --  closure each. CPA in ~40 s.
   CPA (X1 => 0.0,    Y1 => 0.0,    Vx1 =>  250.0, Vy1 => 0.0,
        X2 => 20_000.0, Y2 => 0.0,  Vx2 => -250.0, Vy2 => 0.0,
        T_CPA => T_CPA, Min_Sep => Min_Sep);
   Put_Line ("Head-on T_CPA s : " & T_CPA'Image);
   Put_Line ("Head-on Min_Sep : " & Min_Sep'Image);

   --  Parallel tracks, same direction and speed, 5 km offset.
   CPA (X1 => 0.0, Y1 => 0.0,     Vx1 => 200.0, Vy1 => 0.0,
        X2 => 0.0, Y2 => 5_000.0, Vx2 => 200.0, Vy2 => 0.0,
        T_CPA => T_CPA, Min_Sep => Min_Sep);
   Put_Line ("Parallel T_CPA s: " & T_CPA'Image);
   Put_Line ("Parallel Min_Sep: " & Min_Sep'Image);
end Test_Conflict;
