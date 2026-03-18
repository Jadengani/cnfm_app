// Conditional imports based on platform
// This prevents FFI errors on web while allowing native code on mobile/desktop
export 'unsupported_connection.dart'
  if (dart.library.js_interop) 'unsupported_connection.dart'
  if (dart.library.ffi) 'native_connection.dart';
