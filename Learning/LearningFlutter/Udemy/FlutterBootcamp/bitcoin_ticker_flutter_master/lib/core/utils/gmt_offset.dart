/// How far the machine's clock is ahead of GMT at [time]; daylight saving
/// changes it.
Duration machineGmtOffsetAt(DateTime time) => time.toLocal().timeZoneOffset;
