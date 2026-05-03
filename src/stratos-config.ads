package Stratos.Config is

   --  Mutable runtime configuration. Defaults are set at elaboration;
   --  Load_File overrides them from a key=value file.

   procedure Load_File (Path : String);

   --  Configuration accessors. These are read on the hot path so they
   --  return cached primitive values rather than parsed strings.
   function Sep_Lateral_NM    return Float;
   function Sep_Vertical_Ft   return Float;
   function STCA_Lookahead_S  return Float;
   function Track_Timeout_S   return Float;
   function Kalman_Q_Accel    return Float;
   function Tracks_Capacity   return Positive;

end Stratos.Config;
