--  Root package for the Stratos STCA / MTCD library.
--
--  Stratos is organised as a set of child packages. This root package
--  exists so that consumers can `with Stratos;` for the version constant
--  and shared exceptions without dragging in the full surface.

package Stratos is

   pragma Pure;

   Version : constant String := "0.4.2";

   --  Raised when a configuration value is outside its admissible range.
   Configuration_Error : exception;

   --  Raised when a surveillance message cannot be decoded.
   Decode_Error        : exception;

   --  Raised when an operation is attempted on a track that has been
   --  retired from the store.
   Stale_Track         : exception;

end Stratos;
