with Ada.Calendar;
with Interfaces;

package Stratos.Types is

   --  Strong scalar types for the unit-bearing quantities that flow
   --  through the library. Where the underlying representation matters
   --  (e.g. for ASTERIX decode) we use the Interfaces package.

   subtype Latitude_Deg  is Float range -90.0  .. 90.0;
   subtype Longitude_Deg is Float range -180.0 .. 180.0;

   --  Geometric altitude in feet above mean sea level. Negative values
   --  are admitted (some aerodromes are below MSL).
   subtype Altitude_Ft   is Float range -2000.0 .. 60000.0;

   --  Ground speed in knots.
   subtype Speed_Kt      is Float range 0.0 .. 1500.0;

   --  Track / heading in degrees true, clockwise from north.
   subtype Heading_Deg   is Float range 0.0 .. 360.0;

   --  Vertical rate, feet per minute. Positive = climb.
   subtype VRate_Fpm     is Float range -10000.0 .. 10000.0;

   --  Mode-3/A transponder code, octal 0000..7777 stored as 12 bits.
   type Squawk_Code is mod 2 ** 12;

   --  Mode-S 24-bit ICAO address.
   type ICAO_Address is mod 2 ** 24;

   --  Stratos-internal track identifier. Allocated by the track store.
   type Track_Id is new Positive;
   No_Track : constant Track_Id := Track_Id'Last;

   --  Time of applicability for a surveillance report.
   subtype Time_Of_Day is Ada.Calendar.Time;

   --  Unit conversions. These are the canonical constants used
   --  throughout the library; do not redefine them locally.
   Ft_To_M    : constant := 0.3048;        --  exact
   NM_To_M    : constant := 1852.0;        --  exact (international NM)
   Kt_To_Mps  : constant := 0.514444;      --  1852 / 3600
   Deg_To_Rad : constant := 0.017453292519943295;
   Rad_To_Deg : constant := 57.29577951308232;

   --  Mean Earth radius (IUGG), metres. Used by great-circle routines.
   Earth_R_M  : constant := 6_378_137.0;

   --  Useful renamings for ASTERIX decode.
   subtype U8  is Interfaces.Unsigned_8;
   subtype U16 is Interfaces.Unsigned_16;
   subtype U32 is Interfaces.Unsigned_32;
   subtype I16 is Interfaces.Integer_16;
   subtype I32 is Interfaces.Integer_32;

   type Octet_Array is array (Positive range <>) of U8;

end Stratos.Types;
