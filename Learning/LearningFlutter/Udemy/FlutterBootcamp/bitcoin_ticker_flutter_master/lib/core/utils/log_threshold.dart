/// The level picked for the file or for the console (F16): events of this level
/// and above are taken, and `off` takes none. In the order of `LogLevel`, so
/// that the two compare by index; its names are what is saved.
enum LogThreshold { debug, info, warning, error, off }

typedef LogLevels = ({LogThreshold file, LogThreshold console});

const LogLevels defaultLogLevels = (
  file: LogThreshold.info,
  console: LogThreshold.info,
);
